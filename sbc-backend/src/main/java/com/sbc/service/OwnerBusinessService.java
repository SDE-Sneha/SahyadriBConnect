package com.sbc.service;

import java.time.Instant;
import java.util.List;
import java.util.Objects;
import java.util.UUID;

import com.sbc.dto.OwnerBusinessRequest;
import com.sbc.model.Business;
import com.sbc.model.BusinessStatus;
import com.sbc.persistence.BusinessEntityMapper;
import com.sbc.persistence.entity.AuditLogEntity;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.BusinessLocationEntity;
import com.sbc.persistence.entity.BusinessStatusHistoryEntity;
import com.sbc.persistence.entity.CategoryEntity;
import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.AuditLogJpaRepository;
import com.sbc.persistence.repository.BusinessJpaRepository;
import com.sbc.persistence.repository.BusinessLocationJpaRepository;
import com.sbc.persistence.repository.BusinessStatusHistoryJpaRepository;
import com.sbc.persistence.repository.CategoryJpaRepository;
import com.sbc.security.AuthenticatedUserResolver;
import com.sbc.security.CognitoAccountVerifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.Assert;
import org.springframework.util.StringUtils;
import org.springframework.web.server.ResponseStatusException;

@Service
@Profile("!prod")
@ConditionalOnProperty(name = "sbc.owner-writes.enabled", havingValue = "true")
public class OwnerBusinessService {

    public record Result(Business business, long version) {}

    private final AuthenticatedUserResolver users;
    private final CognitoAccountVerifier accounts;
    private final BusinessJpaRepository businesses;
    private final CategoryJpaRepository categories;
    private final BusinessLocationJpaRepository locations;
    private final BusinessStatusHistoryJpaRepository history;
    private final AuditLogJpaRepository audit;
    private final BusinessEntityMapper mapper;
    private final BusinessStatusRecorder recorder;
    private final String policyVersion;

    public OwnerBusinessService(AuthenticatedUserResolver users, CognitoAccountVerifier accounts,
                                BusinessJpaRepository businesses, CategoryJpaRepository categories,
                                BusinessLocationJpaRepository locations, BusinessStatusHistoryJpaRepository history,
                                AuditLogJpaRepository audit, BusinessEntityMapper mapper, BusinessStatusRecorder recorder,
                                @Value("${sbc.publication.policy-version}") String policyVersion) {
        Assert.hasText(policyVersion, "A publication policy version is required");
        this.users = users;
        this.accounts = accounts;
        this.businesses = businesses;
        this.categories = categories;
        this.locations = locations;
        this.history = history;
        this.audit = audit;
        this.mapper = mapper;
        this.recorder = recorder;
        this.policyVersion = policyVersion;
    }

    @Transactional(readOnly = true)
    public List<Result> getOwnedBusinesses(Jwt jwt) {
        accounts.requireActiveAccount(jwt);
        return users.findAvailableForRead(jwt)
                .map(owner -> businesses.findByOwner_IdAndDeletedAtIsNullOrderByUpdatedAtDescIdDesc(owner.getId())
                        .stream().map(this::toResult).toList())
                .orElseGet(List::of);
    }

    @Transactional(readOnly = true)
    public Result getOwnedBusiness(Jwt jwt, UUID id) {
        accounts.requireActiveAccount(jwt);
        return users.findAvailableForRead(jwt)
                .flatMap(owner -> businesses.findByIdAndOwner_IdAndDeletedAtIsNull(id, owner.getId()))
                .map(this::toResult)
                .orElseThrow(this::listingUnavailable);
    }

    @Transactional
    public Result create(Jwt jwt, OwnerBusinessRequest.Create request) {
        if (!request.publicationConsent() || !policyVersion.equals(request.publicationPolicyVersion())) {
            throw badRequest("Explicit consent to the current publication policy is required");
        }
        UserEntity owner = resolveOwner(jwt);
        OwnerBusinessRequest listing = request.listing();
        CategoryEntity category = categoryFor(listing);
        BusinessEntity business = new BusinessEntity(owner, listing.name(), Instant.now(), policyVersion);
        applyDetails(business, listing);
        business.addCategory(category);
        businesses.saveAndFlush(business);
        locations.save(business.addLocation(listing.countryCode(), listing.region(), listing.city(), true));
        history.save(new BusinessStatusHistoryEntity(business, owner, null, BusinessStatus.PENDING,
                business.getVersion(), null));
        return toResult(business);
    }

    @Transactional
    public Result update(Jwt jwt, UUID id, OwnerBusinessRequest.Update request) {
        UserEntity owner = resolveOwner(jwt);
        BusinessEntity business = ownedBusiness(owner, id, request.expectedVersion());
        OwnerBusinessRequest listing = request.listing();
        CategoryEntity category = categoryFor(listing);
        var primary = business.getLocations().stream()
                .filter(BusinessLocationEntity::isPrimary)
                .findFirst();

        if (primary.isPresent() && matchesPublication(business, primary.get(), listing)) {
            return toResult(business);
        }
        BusinessStatus previous = business.getStatus();
        if (previous == BusinessStatus.SUSPENDED) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Suspended listings cannot be edited");
        }
        if (!request.publicationConsent() || !policyVersion.equals(request.publicationPolicyVersion())) {
            throw new ResponseStatusException(
                    previous == BusinessStatus.APPROVED ? HttpStatus.CONFLICT : HttpStatus.BAD_REQUEST,
                    "Explicit consent to the current publication policy is required for changed public fields");
        }

        applyDetails(business, listing);
        business.refreshPublicationConsent(Instant.now(), policyVersion);
        if (previous == BusinessStatus.APPROVED) {
            business.changeStatus(BusinessStatus.PENDING);
        }
        List.copyOf(business.getCategories()).stream()
                .filter(existing -> !existing.getId().equals(category.getId()))
                .forEach(business::removeCategory);
        business.addCategory(category);
        business.markAggregateUpdated();
        businesses.flush();

        BusinessLocationEntity location = primary.orElseGet(() -> locations.save(
                business.addLocation(listing.countryCode(), listing.region(), listing.city(), true)));
        location.setCity(listing.city());
        location.setRegion(listing.region());
        location.setCountryCode(listing.countryCode());

        if (previous == BusinessStatus.APPROVED) {
            recorder.record(business, owner, previous, null, "BUSINESS_RETURNED_FOR_REVIEW");
        }
        return toResult(business);
    }

    @Transactional
    public void delete(Jwt jwt, UUID id, long expectedVersion) {
        UserEntity owner = resolveOwner(jwt);
        BusinessEntity business = ownedBusiness(owner, id, expectedVersion);
        business.markDeleted();
        audit.save(new AuditLogEntity(owner, "BUSINESS_SOFT_DELETED", AuditLogEntity.TargetType.BUSINESS,
                id, null));
    }

    private UserEntity resolveOwner(Jwt jwt) {
        UserEntity owner = users.resolve(jwt);
        accounts.requireActiveAccount(jwt);
        return owner;
    }

    private BusinessEntity ownedBusiness(UserEntity owner, UUID id, long expectedVersion) {
        BusinessEntity business = businesses.findByIdAndOwner_IdAndDeletedAtIsNull(id, owner.getId())
                .orElseThrow(this::listingUnavailable);
        if (business.getVersion() != expectedVersion) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Listing version has changed");
        }
        return business;
    }

    private ResponseStatusException listingUnavailable() {
        return new ResponseStatusException(HttpStatus.NOT_FOUND, "Listing unavailable");
    }

    private CategoryEntity categoryFor(OwnerBusinessRequest request) {
        return categories.findById(request.categoryId()).orElseThrow(() -> badRequest("Unknown category"));
    }

    private void applyDetails(BusinessEntity business, OwnerBusinessRequest request) {
        String phone = optionalContact(request.phone());
        String email = optionalContact(request.email());
        String website = optionalContact(request.website());
        if (!BusinessPublication.validContact(phone, email, website)) {
            throw badRequest("A contact method is required, and any website must be an HTTP or HTTPS URL");
        }
        business.setName(request.name());
        business.setDescription(request.description());
        business.setPhone(phone);
        business.setEmail(email);
        business.setWebsite(website);
    }

    private boolean matchesPublication(BusinessEntity business, BusinessLocationEntity primary,
                                       OwnerBusinessRequest request) {
        return Objects.equals(business.getName(), request.name())
                && Objects.equals(business.getDescription(), request.description())
                && Objects.equals(business.getPhone(), optionalContact(request.phone()))
                && Objects.equals(business.getEmail(), optionalContact(request.email()))
                && Objects.equals(business.getWebsite(), optionalContact(request.website()))
                && business.getCategories().size() == 1
                && business.getCategories().stream().anyMatch(category -> category.getId().equals(request.categoryId()))
                && Objects.equals(primary.getCity(), request.city())
                && Objects.equals(primary.getRegion(), request.region())
                && Objects.equals(primary.getCountryCode(), request.countryCode());
    }

    private String optionalContact(String value) {
        return StringUtils.hasText(value) ? value : null;
    }

    private ResponseStatusException badRequest(String reason) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, reason);
    }

    private Result toResult(BusinessEntity business) {
        return new Result(mapper.toDomain(business), business.getVersion());
    }
}
