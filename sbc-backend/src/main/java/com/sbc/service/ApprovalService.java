package com.sbc.service;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import com.sbc.dto.OwnerBusinessRequest;
import com.sbc.model.Business;
import com.sbc.model.BusinessStatus;
import com.sbc.persistence.BusinessEntityMapper;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.BusinessLocationEntity;
import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.BusinessJpaRepository;
import com.sbc.security.AuthenticatedUserResolver;
import com.sbc.security.CognitoAccountVerifier;
import com.sbc.security.ModerationAccess;
import jakarta.validation.Validator;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.server.ResponseStatusException;

@Service
@Profile("!prod")
@ConditionalOnProperty(name = "sbc.owner-writes.enabled", havingValue = "true")
public class ApprovalService {

    public record Review(Business business, long version, Instant statusChangedAt) {}

    public enum Action {
        APPROVE(BusinessStatus.PENDING, BusinessStatus.APPROVED, "BUSINESS_APPROVED"),
        REJECT(BusinessStatus.PENDING, BusinessStatus.REJECTED, "BUSINESS_REJECTED"),
        SUSPEND(BusinessStatus.APPROVED, BusinessStatus.SUSPENDED, "BUSINESS_SUSPENDED"),
        REINSTATE(BusinessStatus.SUSPENDED, BusinessStatus.APPROVED, "BUSINESS_REINSTATED");

        private final BusinessStatus from;
        private final BusinessStatus to;
        private final String auditAction;

        Action(BusinessStatus from, BusinessStatus to, String auditAction) {
            this.from = from;
            this.to = to;
            this.auditAction = auditAction;
        }
        // Why what meaning this == REJECT || this == SUSPEND;??
        private boolean requiresReason() {
            return this == REJECT || this == SUSPEND;
        }
    }

    private final BusinessJpaRepository businesses;
    private final BusinessEntityMapper mapper;
    private final ModerationAccess access;
    private final CognitoAccountVerifier accounts;
    private final AuthenticatedUserResolver users;
    private final BusinessStatusRecorder recorder;
    private final Validator validator;

    public ApprovalService(BusinessJpaRepository businesses, BusinessEntityMapper mapper, ModerationAccess access,
                           CognitoAccountVerifier accounts, AuthenticatedUserResolver users,
                           BusinessStatusRecorder recorder, Validator validator) {
        this.businesses = businesses;
        this.mapper = mapper;
        this.access = access;
        this.accounts = accounts;
        this.users = users;
        this.recorder = recorder;   // What is this Why whats recorder??
        this.validator = validator;
    }

    @Transactional(readOnly = true) // Whats this param??
    public List<Review> pending(Jwt jwt) {
        requirePermission(jwt);
        users.findAvailableForRead(jwt);
        accounts.requireActiveAccount(jwt);
        return businesses.findPendingForModeration().stream().map(this::toReview).toList();
    }

    @Transactional
    public Review moderate(Jwt jwt, UUID id, long version, Action action, String reason) {
        requirePermission(jwt);
        if (action.requiresReason() && !StringUtils.hasText(reason)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "A moderation reason is required");
        }
        UserEntity actor = users.resolve(jwt); // get who is asking for the action
        accounts.requireActiveAccount(jwt); // Active jwt token and user session
        BusinessEntity business = businesses.findByIdAndDeletedAtIsNull(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Listing unavailable"));
        if (business.getVersion() != version || business.getStatus() != action.from) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Listing version or status does not match");
        }
        if (action.to == BusinessStatus.APPROVED) {
            validatePublication(business);
        }
        business.changeStatus(action.to);
        businesses.flush();
        recorder.record(business, actor, action.from, StringUtils.hasText(reason) ? reason : null, action.auditAction);
        return toReview(business);
    }

    private void requirePermission(Jwt jwt) {
        if (!access.permits(jwt)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Moderation permission required");
        }
    }

    //  Gets it location and details from Business Entity
    //  Validates the business if legit/valid
    //  getPublicationConsentedAt??

    private void validatePublication(BusinessEntity business) {
        var location = business.getLocations().stream().filter(BusinessLocationEntity::isPrimary).findFirst();
        var category = business.getCategories().stream().findFirst();
        var details = new OwnerBusinessRequest(business.getName(), category.map(c -> c.getId()).orElse(null),
                business.getDescription(), location.map(BusinessLocationEntity::getCity).orElse(null),
                location.map(BusinessLocationEntity::getRegion).orElse(null),
                location.map(BusinessLocationEntity::getCountryCode).orElse(null),
                business.getPhone(), business.getEmail(), business.getWebsite());
        if (!validator.validate(details).isEmpty()
                || !BusinessPublication.validContact(details.phone(), details.email(), details.website())
                || business.getPublicationConsentedAt() == null
                || !StringUtils.hasText(business.getPublicationPolicyVersion())) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Listing does not meet publication requirements");
        }
    }

    private Review toReview(BusinessEntity business) {
        return new Review(mapper.toDomain(business), business.getVersion(), business.getStatusChangedAt());
    }
}
