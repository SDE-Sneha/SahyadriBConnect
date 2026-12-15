package com.sbc.api;

import java.time.Instant;
import java.util.UUID;

import com.sbc.PostgresIntegrationTest;
import com.sbc.model.BusinessStatus;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.CategoryEntity;
import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.CategoryJpaRepository;
import jakarta.persistence.EntityManager;
import jakarta.servlet.Filter;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.EnumSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpMethod;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.context.WebApplicationContext;

import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.hasItems;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.request;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.setup.MockMvcBuilders.webAppContextSetup;

@PostgresIntegrationTest
@Transactional
class BusinessControllerIntegrationTest {

    private static final String API = "/api/businesses";

    @Autowired
    private WebApplicationContext context;

    @Autowired
    @Qualifier("springSecurityFilterChain")
    private Filter security;

    @Autowired
    private EntityManager entityManager;

    @Autowired
    private CategoryJpaRepository categories;

    private MockMvc mvc;
    private UserEntity owner;

    @BeforeEach
    void setUp() {
        mvc = webAppContextSetup(context).addFilters(security).build();
        owner = new UserEntity("https://cognito.example.test/pool", UUID.randomUUID().toString(), "Test owner");
        entityManager.persist(owner);
    }

    @Test
    void listsApprovedBusinessWithCompatiblePublicFields() throws Exception {
        UUID id = listing("Surrey", "food-catering", BusinessStatus.APPROVED, false);
        mvc.perform(get(API)).andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(id.toString()))
                .andExpect(jsonPath("$[0].name").value("Test listing"))
                .andExpect(jsonPath("$[0].description").value("Public description"))
                .andExpect(jsonPath("$[0].category").value("Food & Catering"))
                .andExpect(jsonPath("$[0].city").value("Surrey"))
                .andExpect(jsonPath("$[0].province").value("BC"))
                .andExpect(jsonPath("$[0].phone").value("604-555-0100"))
                .andExpect(jsonPath("$[0].email").value("listing@example.test"))
                .andExpect(jsonPath("$[0].website").value("https://example.test"))
                .andExpect(jsonPath("$[0].status").value("APPROVED"));
    }

    @Test
    void loadsByUuidAndOnlyExposesPublicFields() throws Exception {
        UUID id = listing("Surrey", "food-catering", BusinessStatus.APPROVED, false);
        mvc.perform(get(API + "/{id}", id)).andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(id.toString()))
                .andExpect(jsonPath("$.keys()", containsInAnyOrder("id", "name", "category", "description",
                        "city", "province", "phone", "email", "website", "status")));
    }

    @ParameterizedTest
    @ValueSource(strings = {"B001", "bad-id", "0-0-0-0-0", "00000000-0000-0000-0000-000000000000"})
    void returnsConsistentNotFoundForMalformedAndUnknownIds(String id) throws Exception {
        mvc.perform(get(API + "/{id}", id)).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("Business Not Found"));
    }

    @ParameterizedTest
    @EnumSource(value = BusinessStatus.class, names = {"PENDING", "REJECTED", "SUSPENDED"})
    void excludesUnapprovedListingsFromAllPublicReads(BusinessStatus statusValue) throws Exception {
        UUID id = listing("Surrey", "food-catering", statusValue, false);
        assertInvisible(id);
    }

    @Test
    void excludesSoftDeletedApprovedListingsFromAllPublicReads() throws Exception {
        assertInvisible(listing("Surrey", "food-catering", BusinessStatus.APPROVED, true));
    }

    @Test
    void filtersByCategoryCaseInsensitively() throws Exception {
        UUID id = listing("Surrey", "food-catering", BusinessStatus.APPROVED, false);
        listing("Surrey", "arts-culture", BusinessStatus.APPROVED, false);
        mvc.perform(get(API).param("category", "fOOd & cateRING")).andExpect(status().isOk())
                .andExpect(jsonPath("$[*].id", containsInAnyOrder(id.toString())));
    }

    @Test
    void filtersByPrimaryCityCaseInsensitively() throws Exception {
        UUID id = listing("Surrey", "food-catering", BusinessStatus.APPROVED, false);
        listing("Burnaby", "food-catering", BusinessStatus.APPROVED, false);
        mvc.perform(get(API).param("city", "suRRey")).andExpect(status().isOk())
                .andExpect(jsonPath("$[*].id", containsInAnyOrder(id.toString())));
    }

    @Test
    void combinesFiltersUsingAnd() throws Exception {
        UUID id = listing("Surrey", "food-catering", BusinessStatus.APPROVED, false);
        listing("Burnaby", "food-catering", BusinessStatus.APPROVED, false);
        listing("Surrey", "arts-culture", BusinessStatus.APPROVED, false);
        mvc.perform(get(API).param("city", "surrey").param("category", "food & catering"))
                .andExpect(status().isOk()).andExpect(jsonPath("$[*].id", containsInAnyOrder(id.toString())));
    }

    @ParameterizedTest
    @CsvSource(value = {"category|Food", "category| Food & Catering", "category|Food & Catering ", "category|",
            "city|Surr", "city| Surrey", "city|Surrey ", "city|"}, delimiter = '|',
            ignoreLeadingAndTrailingWhitespace = false)
    void rejectsPartialPaddedAndEmptyFilters(String field, String value) throws Exception {
        listing("Surrey", "food-catering", BusinessStatus.APPROVED, false);
        mvc.perform(get(API).param(field, value == null ? "" : value))
                .andExpect(status().isOk()).andExpect(jsonPath("$").isEmpty());
    }

    @Test
    void returnsFlywayCategoryCatalogWithStableIdsAndSlugs() throws Exception {
        CategoryEntity category = categories.findBySlug("food-catering").orElseThrow();
        mvc.perform(get("/api/categories"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.length()").value(12))
                .andExpect(jsonPath("$[*].slug", hasItems("food-catering", "education-tutoring", "other-services")))
                .andExpect(jsonPath("$[?(@.slug == 'food-catering')].id", containsInAnyOrder(category.getId().toString())))
                .andExpect(jsonPath("$[?(@.slug == 'food-catering')].name", containsInAnyOrder(category.getName())));
    }

    @ParameterizedTest
    @CsvSource({"POST,/api/businesses", "PUT,/api/businesses/B001", "DELETE,/api/businesses/B001",
            "PUT,/api/businesses/B001/approve", "PUT,/api/businesses/B001/reject", "PUT,/api/businesses/B001/suspend"})
    void deniesLegacyMutationPaths(String method, String path) throws Exception {
        mvc.perform(request(HttpMethod.valueOf(method), path).contentType("application/json").content("{}"))
                .andExpect(status().isForbidden());
    }

    private void assertInvisible(UUID id) throws Exception {
        mvc.perform(get(API + "/{id}", id)).andExpect(status().isNotFound());
        mvc.perform(get(API)).andExpect(status().isOk()).andExpect(jsonPath("$").isEmpty());
        mvc.perform(get(API).param("category", "Food & Catering").param("city", "Surrey"))
                .andExpect(status().isOk()).andExpect(jsonPath("$").isEmpty());
    }

    private UUID listing(String city, String category, BusinessStatus status, boolean deleted) {
        BusinessEntity business = new BusinessEntity(owner, "Test listing", Instant.now(), "test-policy");
        business.setDescription("Public description");
        business.setPhone("604-555-0100");
        business.setEmail("listing@example.test");
        business.setWebsite("https://example.test");
        business.addCategory(categories.findBySlug(category).orElseThrow());
        business.changeStatus(status);
        if (deleted) {
            business.markDeleted();
        }
        entityManager.persist(business);
        entityManager.persist(business.addLocation("CA", "BC", city, true));
        entityManager.flush();
        entityManager.clear();
        owner = entityManager.getReference(UserEntity.class, owner.getId());
        return business.getId();
    }
}
