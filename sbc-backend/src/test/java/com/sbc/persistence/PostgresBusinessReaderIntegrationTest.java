package com.sbc.persistence;

import java.time.Instant;
import java.util.UUID;

import com.sbc.PostgresIntegrationTest;
import com.sbc.model.Business;
import com.sbc.model.BusinessStatus;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.CategoryEntity;
import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.BusinessJpaRepository;
import com.sbc.persistence.repository.CategoryJpaRepository;
import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;

@PostgresIntegrationTest
@Transactional
class PostgresBusinessReaderIntegrationTest {

    @Autowired
    private EntityManager entityManager;

    @Autowired
    private JdbcTemplate jdbc;

    @Autowired
    private BusinessJpaRepository businesses;

    @Autowired
    private CategoryJpaRepository categories;

    @Autowired
    private PostgresBusinessReader reader;

    @Test
    void appliesBothMigrationsAndSeedsOnlyTheApprovedCatalog() {
        assertThat(jdbc.queryForList(
                "select version from flyway_schema_history where success and version is not null order by installed_rank",
                String.class)).containsExactly("1", "2");
        assertThat(categories.findAll())
                .allSatisfy(category -> assertThat(category.getParent()).isNull())
                .extracting(CategoryEntity::getName, CategoryEntity::getSlug)
                .containsExactlyInAnyOrder(
                        tuple("Food & Catering", "food-catering"),
                        tuple("Grocery & Retail", "grocery-retail"),
                        tuple("Education & Tutoring", "education-tutoring"),
                        tuple("Technology & IT Services", "technology-it-services"),
                        tuple("Professional Services", "professional-services"),
                        tuple("Health & Wellness", "health-wellness"),
                        tuple("Beauty & Personal Care", "beauty-personal-care"),
                        tuple("Home & Maintenance", "home-maintenance"),
                        tuple("Arts & Culture", "arts-culture"),
                        tuple("Events & Entertainment", "events-entertainment"),
                        tuple("Travel & Transportation", "travel-transportation"),
                        tuple("Other Services", "other-services"));
        assertThat(businesses.count()).isZero();
        assertThat(jdbc.queryForObject("select count(*) from users", Long.class)).isZero();
    }

    @Test
    void scopesUuidLookupsAndPublicVisibility() {
        UserEntity owner = owner();
        UserEntity otherOwner = owner();
        CategoryEntity category = category("food-catering");
        BusinessEntity approved = business(owner, category, "Surrey", BusinessStatus.APPROVED);
        BusinessEntity pending = business(owner, category, "Surrey", BusinessStatus.PENDING);
        BusinessEntity rejected = business(owner, category, "Surrey", BusinessStatus.REJECTED);
        BusinessEntity suspended = business(owner, category, "Surrey", BusinessStatus.SUSPENDED);
        BusinessEntity deleted = business(owner, category, "Surrey", BusinessStatus.APPROVED);
        deleted.markDeleted();
        flushAndClear();

        assertThat(businesses.findById(deleted.getId())).isPresent();
        assertThat(businesses.findByIdAndOwner_IdAndDeletedAtIsNull(pending.getId(), owner.getId())).isPresent();
        assertThat(businesses.findByIdAndOwner_IdAndDeletedAtIsNull(pending.getId(), otherOwner.getId())).isEmpty();
        assertThat(businesses.findByIdAndOwner_IdAndDeletedAtIsNull(deleted.getId(), owner.getId())).isEmpty();
        assertThat(reader.findPublicById(approved.getId())).isPresent();
        for (UUID hiddenId : new UUID[] {pending.getId(), rejected.getId(), suspended.getId(), deleted.getId(),
                UUID.randomUUID()}) {
            assertThat(reader.findPublicById(hiddenId)).isEmpty();
        }
        assertThat(reader.findPublicBusinesses(null, null)).extracting(Business::getId)
                .containsExactly(approved.getId().toString());
        assertThat(reader.findPublicBusinesses("food & catering", "surrey")).extracting(Business::getId)
                .containsExactly(approved.getId().toString());
    }

    @Test
    void matchesWholeCategoryAndPrimaryCityWithoutTrimmingOrDuplicatingBusinesses() {
        UserEntity owner = owner();
        CategoryEntity food = category("food-catering");
        CategoryEntity education = category("education-tutoring");
        BusinessEntity surreyFood = business(owner, food, "Surrey", BusinessStatus.APPROVED);
        BusinessEntity burnabyFood = business(owner, food, "Burnaby", BusinessStatus.APPROVED);
        BusinessEntity surreyEducation = business(owner, education, "Surrey", BusinessStatus.APPROVED);
        CategoryEntity sameName = new CategoryEntity("alternate-food", food.getName());
        entityManager.persist(sameName);
        surreyFood.addCategory(sameName);
        entityManager.persist(surreyFood.addLocation("CA", "BC", "Burnaby", false));
        flushAndClear();

        assertThat(reader.findPublicBusinesses("fOoD & CaTeRiNg", null)).extracting(Business::getId)
                .containsExactlyInAnyOrder(surreyFood.getId().toString(), burnabyFood.getId().toString());
        assertThat(reader.findPublicBusinesses(null, "sUrReY")).extracting(Business::getId)
                .containsExactlyInAnyOrder(surreyFood.getId().toString(), surreyEducation.getId().toString());
        assertThat(reader.findPublicBusinesses("Food & Catering", "Surrey")).extracting(Business::getId)
                .containsExactly(surreyFood.getId().toString());
        assertThat(reader.findPublicBusinesses(null, "Burnaby")).extracting(Business::getId)
                .containsExactly(burnabyFood.getId().toString());
        for (String category : new String[] {"Food", " Food & Catering", "Food & Catering ", ""}) {
            assertThat(reader.findPublicBusinesses(category, null)).isEmpty();
        }
        for (String city : new String[] {"Surr", " Surrey", "Surrey ", ""}) {
            assertThat(reader.findPublicBusinesses(null, city)).isEmpty();
        }
    }

    @Test
    void mapsExistingDomainFieldsFromThePrimaryLocation() {
        BusinessEntity entity = business(owner(), category("food-catering"), "Surrey", BusinessStatus.APPROVED);
        entity.setDescription("Directory description");
        entity.setPhone("604-555-0100");
        entity.setWebsite("https://example.test");
        entityManager.persist(entity.addLocation("US", "WA", "Seattle", false));
        flushAndClear();

        assertThat(reader.findPublicById(entity.getId())).hasValueSatisfying(business ->
                assertThat(business).usingRecursiveComparison().isEqualTo(new Business(
                        entity.getId().toString(), entity.getName(), "Food & Catering", "Directory description",
                        "Surrey", "BC", "604-555-0100", "business@example.test", "https://example.test",
                        BusinessStatus.APPROVED)));
    }

    private CategoryEntity category(String slug) {
        return categories.findBySlug(slug).orElseThrow();
    }

    private UserEntity owner() {
        UserEntity owner = new UserEntity("https://cognito.example.test/pool", UUID.randomUUID().toString(),
                "Test owner");
        entityManager.persist(owner);
        return owner;
    }

    private BusinessEntity business(UserEntity owner, CategoryEntity category, String city, BusinessStatus status) {
        BusinessEntity entity = new BusinessEntity(owner, "Test directory business", Instant.parse("2025-01-01T00:00:00Z"),
                "test-policy-v1");
        entity.setEmail("business@example.test");
        entity.changeStatus(status);
        entity.addCategory(category);
        entityManager.persist(entity);
        entityManager.persist(entity.addLocation("CA", "BC", city, true));
        return entity;
    }

    private void flushAndClear() {
        entityManager.flush();
        entityManager.clear();
    }
}
