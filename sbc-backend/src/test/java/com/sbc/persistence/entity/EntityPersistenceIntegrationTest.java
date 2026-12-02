package com.sbc.persistence.entity;

import com.sbc.model.BusinessStatus;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import jakarta.persistence.metamodel.EntityType;
import org.hibernate.exception.ConstraintViolationException;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;

@SpringBootTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@Transactional
class EntityPersistenceIntegrationTest {

    @PersistenceContext
    private EntityManager entityManager;

    @Test
    void registersAllDirectoryEntities() {
        assertThat(entityManager.getMetamodel().getEntities())
                .<Class<?>>extracting(EntityType::getJavaType)
                .contains(
                        UserEntity.class,
                        CategoryEntity.class,
                        BusinessEntity.class,
                        BusinessLocationEntity.class,
                        BusinessStatusHistoryEntity.class,
                        AuditLogEntity.class,
                        AccountDeletionRequestEntity.class);
    }

    @Test
    void persistsAndReloadsUser() {
        UserEntity user = persistUser();

        flushAndClear();

        UserEntity stored = entityManager.find(UserEntity.class, user.getId());
        assertThat(stored.getCognitoIssuer()).isEqualTo(user.getCognitoIssuer());
        assertThat(stored.getCognitoSubject()).isEqualTo(user.getCognitoSubject());
        assertThat(stored.getDisplayName()).isEqualTo(user.getDisplayName());
        assertThat(stored.getCreatedAt()).isNotNull();
        assertThat(stored.getUpdatedAt()).isNotNull();
    }

    @Test
    void persistsAndReloadsParentAndChildCategories() {
        CategoryEntity parent = persist(new CategoryEntity(uniqueValue(), "Food"));
        CategoryEntity child = persist(new CategoryEntity(uniqueValue(), "Restaurants", parent));

        flushAndClear();

        CategoryEntity stored = entityManager.find(CategoryEntity.class, child.getId());
        assertThat(stored.getSlug()).isEqualTo(child.getSlug());
        assertThat(stored.getName()).isEqualTo("Restaurants");
        assertThat(stored.getParent().getId()).isEqualTo(parent.getId());
        assertThat(stored.getParent().getSlug()).isEqualTo(parent.getSlug());
        assertThat(stored.getParent().getName()).isEqualTo("Food");
        assertThat(stored.getParent().getParent()).isNull();
    }

    @Test
    void persistsBusinessOwnershipLocationsAndSharedCategories() {
        UserEntity owner = persistUser();
        BusinessEntity business = persistBusiness(owner);
        BusinessEntity otherBusiness = persistBusiness(owner);
        CategoryEntity shared = persist(new CategoryEntity(uniqueValue(), "Food"));
        CategoryEntity exclusive = persist(new CategoryEntity(uniqueValue(), "Restaurants"));
        business.addCategory(shared);
        business.addCategory(exclusive);
        otherBusiness.addCategory(shared);

        BusinessLocationEntity primary = persist(business.addLocation("CA", "BC", "Surrey", true));
        primary.setPostalCode("V3T 1V8");
        primary.setAddressLine1("100 Main Street");
        BusinessLocationEntity secondary = persist(business.addLocation("CA", "BC", "Burnaby", false));

        flushAndClear();

        BusinessEntity stored = entityManager.find(BusinessEntity.class, business.getId());
        assertThat(stored.getOwner().getId()).isEqualTo(owner.getId());
        assertThat(stored.getName()).isEqualTo(business.getName());
        assertThat(stored.getEmail()).isEqualTo(business.getEmail());
        assertThat(stored.getStatus()).isEqualTo(BusinessStatus.PENDING);
        assertThat(stored.getPublicationConsentedAt()).isEqualTo(business.getPublicationConsentedAt());
        assertThat(stored.getPublicationPolicyVersion()).isEqualTo(business.getPublicationPolicyVersion());
        assertThat(stored.getCategories()).extracting(CategoryEntity::getId)
                .containsExactlyInAnyOrder(shared.getId(), exclusive.getId());
        assertThat(entityManager.find(BusinessEntity.class, otherBusiness.getId()).getCategories())
                .extracting(CategoryEntity::getId).containsExactly(shared.getId());
        assertThat(stored.getLocations()).extracting(BusinessLocationEntity::getId)
                .containsExactlyInAnyOrder(primary.getId(), secondary.getId());
        assertThat(stored.getLocations()).filteredOn(BusinessLocationEntity::isPrimary)
                .extracting(BusinessLocationEntity::getId).containsExactly(primary.getId());

        BusinessLocationEntity storedPrimary = entityManager.find(BusinessLocationEntity.class, primary.getId());
        assertThat(storedPrimary.getBusiness().getId()).isEqualTo(business.getId());
        assertThat(storedPrimary.getCountryCode()).isEqualTo("CA");
        assertThat(storedPrimary.getRegion()).isEqualTo("BC");
        assertThat(storedPrimary.getCity()).isEqualTo("Surrey");
        assertThat(storedPrimary.getPostalCode()).isEqualTo("V3T 1V8");
        assertThat(storedPrimary.getAddressLine1()).isEqualTo("100 Main Street");
    }

    @Test
    void persistsStatusHistoryAndAuditLogForBusinessTransition() {
        BusinessEntity business = persistBusiness(persistUser());
        UserEntity actor = persistUser();
        entityManager.flush();
        BusinessStatusHistoryEntity initial = persist(new BusinessStatusHistoryEntity(
                business, business.getOwner(), null, BusinessStatus.PENDING, business.getVersion(), null));

        business.changeStatus(BusinessStatus.REJECTED);
        entityManager.flush();
        BusinessStatusHistoryEntity transition = persist(new BusinessStatusHistoryEntity(
                business, actor, BusinessStatus.PENDING, BusinessStatus.REJECTED,
                business.getVersion(), "Incomplete listing"));
        AuditLogEntity audit = persist(new AuditLogEntity(
                actor, "BUSINESS_REJECTED", AuditLogEntity.TargetType.BUSINESS, business.getId(),
                "INCOMPLETE_LISTING"));

        flushAndClear();

        BusinessStatusHistoryEntity storedInitial =
                entityManager.find(BusinessStatusHistoryEntity.class, initial.getId());
        assertThat(storedInitial.getBusiness().getId()).isEqualTo(business.getId());
        assertThat(storedInitial.getFromStatus()).isNull();
        assertThat(storedInitial.getToStatus()).isEqualTo(BusinessStatus.PENDING);
        assertThat(storedInitial.getBusinessVersion()).isZero();

        BusinessStatusHistoryEntity storedTransition =
                entityManager.find(BusinessStatusHistoryEntity.class, transition.getId());
        assertThat(storedTransition.getBusiness().getId()).isEqualTo(business.getId());
        assertThat(storedTransition.getBusiness().getStatus()).isEqualTo(BusinessStatus.REJECTED);
        assertThat(storedTransition.getActor().getId()).isEqualTo(actor.getId());
        assertThat(storedTransition.getFromStatus()).isEqualTo(BusinessStatus.PENDING);
        assertThat(storedTransition.getToStatus()).isEqualTo(BusinessStatus.REJECTED);
        assertThat(storedTransition.getBusinessVersion()).isEqualTo(business.getVersion());
        assertThat(storedTransition.getReason()).isEqualTo("Incomplete listing");
        assertThat(storedTransition.getOccurredAt()).isNotNull();

        AuditLogEntity storedAudit = entityManager.find(AuditLogEntity.class, audit.getId());
        assertThat(storedAudit.getActor().getId()).isEqualTo(actor.getId());
        assertThat(storedAudit.getAction()).isEqualTo("BUSINESS_REJECTED");
        assertThat(storedAudit.getTargetType()).isEqualTo(AuditLogEntity.TargetType.BUSINESS);
        assertThat(storedAudit.getTargetId()).isEqualTo(business.getId());
        assertThat(storedAudit.getOutcome()).isEqualTo("SUCCESS");
        assertThat(storedAudit.getReasonCode()).isEqualTo("INCOMPLETE_LISTING");
        assertThat(storedAudit.getOccurredAt()).isNotNull();
    }

    @Test
    void persistsAndReloadsPendingAccountDeletionRequest() {
        UserEntity user = persistUser();
        AccountDeletionRequestEntity request = persist(new AccountDeletionRequestEntity(user));

        flushAndClear();

        AccountDeletionRequestEntity stored = entityManager.find(AccountDeletionRequestEntity.class, request.getId());
        assertThat(stored.getUser().getId()).isEqualTo(user.getId());
        assertThat(stored.getRequestedAt()).isNotNull();
        assertThat(stored.getNextAttemptAt()).isEqualTo(stored.getRequestedAt());
        assertThat(stored.getAttemptCount()).isZero();
        assertThat(stored.getLeaseToken()).isNull();
        assertThat(stored.getLeaseExpiresAt()).isNull();
        assertThat(stored.getLastErrorCode()).isNull();
        assertThat(stored.isCompleted()).isFalse();
    }

    @Test
    void incrementsBusinessVersionOnUpdate() {
        UUID id = persistBusiness(persistUser()).getId();
        flushAndClear();

        BusinessEntity business = entityManager.find(BusinessEntity.class, id);
        long initialVersion = business.getVersion();
        business.setName(uniqueValue());
        flushAndClear();

        BusinessEntity updated = entityManager.find(BusinessEntity.class, id);
        assertThat(updated.getName()).isEqualTo(business.getName());
        assertThat(updated.getVersion()).isEqualTo(initialVersion + 1);
    }

    @Test
    void rejectsDuplicateCognitoIdentity() {
        UserEntity user = persistUser();
        persist(new UserEntity(user.getCognitoIssuer(), uniqueValue(), "Another user"));
        persist(new UserEntity("https://cognito.example.test/" + uniqueValue(),
                user.getCognitoSubject(), "User from another issuer"));
        flushAndClear();

        persist(new UserEntity(user.getCognitoIssuer(), user.getCognitoSubject(), "Duplicate user"));
        assertUniqueViolation("uq_users_cognito_identity");
    }

    @Test
    void rejectsDuplicateCategorySlug() {
        CategoryEntity category = persist(new CategoryEntity(uniqueValue(), "Food"));
        flushAndClear();

        persist(new CategoryEntity(category.getSlug(), "Another category"));
        assertUniqueViolation("uq_categories_slug");
    }

    @Test
    void rejectsSecondPrimaryLocationForSameBusiness() {
        UserEntity owner = persistUser();
        BusinessEntity business = persistBusiness(owner);
        BusinessEntity otherBusiness = persistBusiness(owner);
        persist(business.addLocation("CA", "BC", "Surrey", true));
        persist(business.addLocation("CA", "BC", "Burnaby", false));
        persist(business.addLocation("CA", "BC", "Richmond", false));
        persist(otherBusiness.addLocation("CA", "BC", "Surrey", true));
        flushAndClear();

        BusinessEntity stored = entityManager.find(BusinessEntity.class, business.getId());
        persist(stored.addLocation("CA", "BC", "Vancouver", true));
        assertUniqueViolation("ux_business_locations_primary");
    }

    @Test
    void rejectsSecondAccountDeletionRequestForSameUser() {
        UserEntity user = persistUser();
        persist(new AccountDeletionRequestEntity(user));
        flushAndClear();

        UserEntity stored = entityManager.find(UserEntity.class, user.getId());
        persist(new AccountDeletionRequestEntity(stored));
        assertUniqueViolation("uq_account_deletion_requests_user");
    }

    private void assertUniqueViolation(String constraintName) {
        ConstraintViolationException violation =
                assertThrows(ConstraintViolationException.class, entityManager::flush);
        assertThat(violation.getSQLState()).isEqualTo("23505");
        assertThat(violation.getConstraintName()).isEqualTo(constraintName);
    }

    private UserEntity persistUser() {
        return persist(new UserEntity("https://cognito.example.test/" + uniqueValue(),
                uniqueValue(), "Persistence test user"));
    }

    private BusinessEntity persistBusiness(UserEntity owner) {
        String name = uniqueValue();
        BusinessEntity business = new BusinessEntity(owner, name, Instant.ofEpochSecond(1_750_000_000), "v1");
        business.setEmail(name + "@example.test");
        return persist(business);
    }

    private <T> T persist(T entity) {
        entityManager.persist(entity);
        return entity;
    }

    private void flushAndClear() {
        entityManager.flush();
        entityManager.clear();
    }

    private static String uniqueValue() {
        return "sbc-test-" + UUID.randomUUID();
    }
}
