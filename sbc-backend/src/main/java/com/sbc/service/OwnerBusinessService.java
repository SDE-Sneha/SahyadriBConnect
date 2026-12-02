package com.sbc.service;

import java.net.URI;
import java.time.Instant;
import java.util.List;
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
    private final String policyVersion;

    public OwnerBusinessService(AuthenticatedUserResolver users, CognitoAccountVerifier accounts,
                                BusinessJpaRepository businesses, CategoryJpaRepository categories,
                                BusinessLocationJpaRepository locations, BusinessStatusHistoryJpaRepository history,
                                AuditLogJpaRepository audit, BusinessEntityMapper mapper,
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
        this.policyVersion = policyVersion;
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
        BusinessEntity business = ownedBusiness(resolveOwner(jwt), id, request.expectedVersion());
        if (business.getStatus() == BusinessStatus.APPROVED) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Approved listings require review after editing");
        }

        OwnerBusinessRequest listing = request.listing();
        CategoryEntity category = categoryFor(listing);
        applyDetails(business, listing);
        List.copyOf(business.getCategories()).stream()
                .filter(existing -> !existing.getId().equals(category.getId()))
                .forEach(business::removeCategory);
        business.addCategory(category);

        BusinessLocationEntity primary = business.getLocations().stream()
                .filter(BusinessLocationEntity::isPrimary)
                .findFirst()
                .orElseGet(() -> locations.save(
                        business.addLocation(listing.countryCode(), listing.region(), listing.city(), true)));
        primary.setCity(listing.city());
        primary.setRegion(listing.region());
        primary.setCountryCode(listing.countryCode());

        business.markAggregateUpdated();
        businesses.flush();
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
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Listing unavailable"));
        if (business.getVersion() != expectedVersion) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Listing version has changed");
        }
        return business;
    }

    private CategoryEntity categoryFor(OwnerBusinessRequest request) {
        return categories.findById(request.categoryId()).orElseThrow(() -> badRequest("Unknown category"));
    }

    private void applyDetails(BusinessEntity business, OwnerBusinessRequest request) {
        String phone = optionalContact(request.phone());
        String email = optionalContact(request.email());
        String website = optionalContact(request.website());
        if (phone == null && email == null && website == null) {
            throw badRequest("At least one contact method is required");
        }
        if (website != null) {
            try {
                URI uri = URI.create(website);
                if (uri.getHost() == null || uri.getUserInfo() != null
                        || !("https".equalsIgnoreCase(uri.getScheme()) || "http".equalsIgnoreCase(uri.getScheme()))) {
                    throw badRequest("Website must be an HTTP or HTTPS URL");
                }
            } catch (IllegalArgumentException invalid) {
                throw badRequest("Website must be an HTTP or HTTPS URL");
            }
        }
        business.setName(request.name());
        business.setDescription(request.description());
        business.setPhone(phone);
        business.setEmail(email);
        business.setWebsite(website);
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
