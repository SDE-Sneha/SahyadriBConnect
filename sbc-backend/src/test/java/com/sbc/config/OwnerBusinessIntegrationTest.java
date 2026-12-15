package com.sbc.config;

import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

import com.nimbusds.jose.JOSEObjectType;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.gen.RSAKeyGenerator;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import com.sbc.PostgresIntegrationTest;
import com.sbc.model.BusinessStatus;
import com.sbc.persistence.repository.AuditLogJpaRepository;
import com.sbc.persistence.repository.BusinessJpaRepository;
import com.sbc.persistence.repository.BusinessStatusHistoryJpaRepository;
import com.sbc.persistence.repository.CategoryJpaRepository;
import com.sbc.security.CognitoAccountVerifier;
import jakarta.servlet.Filter;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.context.WebApplicationContext;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.ObjectMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.doAnswer;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.setup.MockMvcBuilders.webAppContextSetup;

@PostgresIntegrationTest
@TestPropertySource(properties = {
        "sbc.owner-writes.enabled=true",
        "sbc.cognito.issuer=https://cognito.example.test/pool",
        "sbc.cognito.client-id=test-client",
        "sbc.cognito.moderator-group=test-directory-moderators",
        "sbc.publication.policy-version=test-policy-v1"
})
class OwnerBusinessIntegrationTest {

    private static final String ADMIN = "/api/admin/businesses";
    private static final String GROUP = "test-directory-moderators";
    private static final String API = "/api/owner/businesses";
    private static final String ISSUER = "https://cognito.example.test/pool";
    private static final String CLIENT = "test-client";
    private static final String POLICY = "test-policy-v1";
    private static final RSAKey KEY = key();

    @TestBean(methodName = "testDecoder")
    private JwtDecoder ownerJwtDecoder;

    @MockitoBean
    private CognitoAccountVerifier accountVerifier;

    @MockitoSpyBean
    private BusinessStatusHistoryJpaRepository history;

    @MockitoSpyBean
    private AuditLogJpaRepository audit;

    @Autowired
    @Qualifier("springSecurityFilterChain")
    private Filter security;

    @Autowired
    private WebApplicationContext context;

    @Autowired
    private ObjectMapper json;

    @Autowired
    private JdbcTemplate jdbc;

    @Autowired
    private BusinessJpaRepository businesses;

    @MockitoSpyBean
    private CategoryJpaRepository categories;

    @Autowired
    private PlatformTransactionManager transactions;

    private MockMvc mvc;
    private UUID food;
    private UUID education;

    @BeforeEach
    void setUp() {
        mvc = webAppContextSetup(context).addFilters(security).build();
        food = categories.findBySlug("food-catering").orElseThrow().getId();
        education = categories.findBySlug("education-tutoring").orElseThrow().getId();
    }

    @Test
    void createsPendingListingAndReusesTheVerifiedOwner() throws Exception {
        String subject = UUID.randomUUID().toString();
        String token = accessToken(subject);
        UUID id = create(token);
        UUID second = create(token);

        assertThat(id).isNotEqualTo(second);
        assertThat(identityCount(subject)).isEqualTo(1);
        UUID actor = userId(subject);
        assertThat(jdbc.queryForObject("select owner_id from businesses where id = ?", UUID.class, id))
                .isEqualTo(actor);
        assertThat(jdbc.queryForObject("select publication_policy_version from businesses where id = ?",
                String.class, id)).isEqualTo(POLICY);
        assertThat(jdbc.queryForObject("select publication_consented_at is not null from businesses where id = ?",
                Boolean.class, id)).isTrue();
        assertThat(jdbc.queryForObject("""
                select count(*) from business_status_history where business_id = ? and actor_user_id = ?
                and from_status is null and to_status = 'PENDING' and business_version = 0
                """, Long.class, id, actor)).isEqualTo(1);
        assertThat(jdbc.queryForObject("""
                select count(*) from business_locations where business_id = ? and is_primary
                and city = 'Surrey' and region = 'BC' and country_code = 'CA'
                """, Long.class, id)).isEqualTo(1);
        assertThat(jdbc.queryForObject("select category_id from business_categories where business_id = ?",
                UUID.class, id)).isEqualTo(food);
        assertThat(businesses.findPublicById(id)).isEmpty();
    }

    @Test
    void resolvesConcurrentFirstWritesToOneUser() throws Exception {
        String subject = UUID.randomUUID().toString();
        String token = accessToken(subject);
        try (var executor = Executors.newFixedThreadPool(2)) {
            var ready = new CountDownLatch(2);
            var start = new CountDownLatch(1);
            java.util.concurrent.Callable<UUID> request = () -> {
                ready.countDown();
                assertThat(start.await(5, TimeUnit.SECONDS)).isTrue();
                return create(token);
            };
            var first = executor.submit(request);
            var second = executor.submit(request);
            assertThat(ready.await(5, TimeUnit.SECONDS)).isTrue();
            start.countDown();
            assertThat(first.get(15, TimeUnit.SECONDS)).isNotEqualTo(second.get(15, TimeUnit.SECONDS));
        }
        assertThat(identityCount(subject)).isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from businesses where owner_id = ?", Long.class,
                userId(subject))).isEqualTo(2);
    }

    @Test
    void rejectsMissingConsentWrongPolicyMissingContactAndUnknownCategory() throws Exception {
        String subject = UUID.randomUUID().toString();
        String token = accessToken(subject);
        var missingConsent = Map.of("listing", listing(food, "Surrey"), "publicationPolicyVersion", POLICY);
        sendCreate(token, missingConsent).andExpect(status().isBadRequest());
        sendCreate(token, createBody(listing(food, "Surrey"), true, "stale-policy"))
                .andExpect(status().isBadRequest());
        var noContact = listing(food, "Surrey");
        noContact.remove("email");
        sendCreate(token, createBody(noContact, true, POLICY)).andExpect(status().isBadRequest());
        var invalidContact = listing(food, "Surrey");
        invalidContact.put("website", "javascript:alert(1)");
        sendCreate(token, createBody(invalidContact, true, POLICY)).andExpect(status().isBadRequest());
        sendCreate(token, createBody(listing(UUID.randomUUID(), "Surrey"), true, POLICY))
                .andExpect(status().isBadRequest());
        assertThat(identityCount(subject)).isZero();
    }

    @Test
    void requiresVerifiedCognitoAccessTokensThroughTheSecurityChain() throws Exception {
        var payload = createBody(listing(food, "Surrey"), true, POLICY);
        sendCreate(null, payload).andExpect(status().isUnauthorized());
        mvc.perform(put(API + "/" + UUID.randomUUID())).andExpect(status().isUnauthorized());
        mvc.perform(delete(API + "/" + UUID.randomUUID())).andExpect(status().isUnauthorized());
        String subject = UUID.randomUUID().toString();
        Instant future = Instant.now().plusSeconds(600);
        for (String invalid : new String[] {
                token(KEY, ISSUER, CLIENT, "id", subject, future),
                token(KEY, ISSUER, "another-client", "access", subject, future),
                token(KEY, "https://other.example.test/pool", CLIENT, "access", subject, future),
                token(KEY, ISSUER, CLIENT, "access", subject, Instant.now().minusSeconds(1)),
                token(KEY, ISSUER, CLIENT, "access", subject, null),
                token(KEY, ISSUER, CLIENT, "access", "", future),
                token(KEY, ISSUER, CLIENT, "access", CLIENT, future),
                token(key(), ISSUER, CLIENT, "access", subject, future)}) {
            sendCreate(invalid, payload).andExpect(status().isUnauthorized());
        }
        mvc.perform(post("/api/businesses").header("Authorization", "Bearer " + accessToken(subject)))
                .andExpect(status().isForbidden());
        mvc.perform(put("/api/businesses/B001/approve").header("Authorization", "Bearer " + accessToken(subject)))
                .andExpect(status().isForbidden());
        verifyNoInteractions(accountVerifier);
        assertThat(identityCount(subject)).isZero();
    }

    @Test
    void scopesUpdatesAndDeletionToTheOwnerAndRejectsStaleVersions() throws Exception {
        String subject = UUID.randomUUID().toString();
        String owner = accessToken(subject);
        String outsider = accessToken(UUID.randomUUID().toString());
        UUID id = create(owner);
        sendUpdate(outsider, id, listing(education, "Burnaby"), 0).andExpect(status().isNotFound());
        sendDelete(outsider, id, 0).andExpect(status().isNotFound());
        var update = listing(education, "Burnaby");
        update.put("name", "Updated listing");
        update.put("status", "APPROVED");
        update.put("ownerId", UUID.randomUUID());
        update.put("publicationPolicyVersion", "forged");
        sendUpdate(owner, id, update, 0)
                .andExpect(status().isOk()).andExpect(jsonPath("$.version").value(1))
                .andExpect(jsonPath("$.business.status").value("PENDING"))
                .andExpect(jsonPath("$.business.name").value("Updated listing"))
                .andExpect(jsonPath("$.business.category").value("Education & Tutoring"))
                .andExpect(jsonPath("$.business.city").value("Burnaby"));
        sendUpdate(owner, id, update, 0).andExpect(status().isConflict());
        sendDelete(owner, id, 0).andExpect(status().isConflict());
        assertThat(jdbc.queryForObject("select owner_id from businesses where id = ?", UUID.class, id))
                .isEqualTo(userId(subject));
        assertThat(jdbc.queryForObject("select publication_policy_version from businesses where id = ?",
                String.class, id)).isEqualTo(POLICY);
    }

    @Test
    void versionsCategoryOnlyAndLocationOnlyUpdatesAndSerializesCompetingWrites() throws Exception {
        String token = accessToken(UUID.randomUUID().toString());
        UUID id = create(token);
        sendUpdate(token, id, listing(education, "Surrey"), 0)
                .andExpect(status().isOk()).andExpect(jsonPath("$.version").value(1));
        sendUpdate(token, id, listing(education, "Burnaby"), 1)
                .andExpect(status().isOk()).andExpect(jsonPath("$.version").value(2));

        try (var executor = Executors.newFixedThreadPool(2)) {
            var start = new CountDownLatch(1);
            var categoryEdit = executor.submit(() -> {
                assertThat(start.await(5, TimeUnit.SECONDS)).isTrue();
                return sendUpdate(token, id, listing(food, "Burnaby"), 2).andReturn().getResponse().getStatus();
            });
            var locationEdit = executor.submit(() -> {
                assertThat(start.await(5, TimeUnit.SECONDS)).isTrue();
                return sendUpdate(token, id, listing(education, "Vancouver"), 2).andReturn().getResponse().getStatus();
            });
            start.countDown();
            assertThat(new Integer[] {categoryEdit.get(15, TimeUnit.SECONDS), locationEdit.get(15, TimeUnit.SECONDS)})
                    .containsExactlyInAnyOrder(200, 409);
        }
        assertThat(businesses.findById(id).orElseThrow().getVersion()).isEqualTo(3);
    }

    @Test
    void rollsBackAnAggregateEditWhenAnotherTransactionChangesTheVersionAfterLoad() throws Exception {
        String token = accessToken(UUID.randomUUID().toString());
        UUID id = create(token);
        var replacementCategory = categories.findById(education).orElseThrow();
        var competingWrite = new TransactionTemplate(transactions);
        competingWrite.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        doAnswer(invocation -> {
            competingWrite.executeWithoutResult(status -> jdbc.update("""
                    update businesses set version = version + 1, name = 'Concurrent edit' where id = ?
                    """, id));
            return Optional.of(replacementCategory);
        }).when(categories).findById(education);

        sendUpdate(token, id, listing(education, "Burnaby"), 0).andExpect(status().isConflict());
        assertThat(businesses.findById(id).orElseThrow().getName()).isEqualTo("Concurrent edit");
        assertThat(jdbc.queryForObject("select category_id from business_categories where business_id = ?",
                UUID.class, id)).isEqualTo(food);
        assertThat(jdbc.queryForObject("select city from business_locations where business_id = ? and is_primary",
                String.class, id)).isEqualTo("Surrey");
    }

    @Test
    void blocksDeletingAccountsAndCannotReprovisionAnErasedIdentityWithAnInactiveToken() throws Exception {
        String subject = UUID.randomUUID().toString();
        String token = accessToken(subject);
        UUID id = create(token);
        jdbc.update("update users set deletion_started_at = now() where id = ?", userId(subject));
        sendCreate(token, createBody(listing(food, "Surrey"), true, POLICY)).andExpect(status().isForbidden());
        sendUpdate(token, id, listing(education, "Surrey"), 0).andExpect(status().isForbidden());
        sendDelete(token, id, 0).andExpect(status().isForbidden());

        jdbc.update("""
                update users set deleted_at = now(), cognito_issuer = null, cognito_subject = null where id = ?
                """, userId(subject));
        doThrow(new ResponseStatusException(HttpStatus.FORBIDDEN))
                .when(accountVerifier).requireActiveAccount(argThat((Jwt jwt) -> subject.equals(jwt.getSubject())));
        sendCreate(token, createBody(listing(food, "Surrey"), true, POLICY)).andExpect(status().isForbidden());
        assertThat(identityCount(subject)).isZero();
    }

    @Test
    void blocksApprovedEditsAndSoftDeletesWithAnAuditRecord() throws Exception {
        String subject = UUID.randomUUID().toString();
        String token = accessToken(subject);
        UUID id = create(token);
        jdbc.update("update businesses set status = 'APPROVED' where id = ?", id);
        sendUpdate(token, id, listing(food, "Burnaby"), 0, false).andExpect(status().isConflict());
        assertThat(businesses.findPublicById(id)).isPresent();
        sendDelete(token, id, 0).andExpect(status().isNoContent());
        assertThat(businesses.findPublicById(id)).isEmpty();
        assertThat(businesses.findByIdAndOwner_IdAndDeletedAtIsNull(id, userId(subject))).isEmpty();
        assertThat(businesses.findById(id).orElseThrow().isDeleted()).isTrue();
        assertThat(jdbc.queryForObject("select count(*) from business_status_history where business_id = ?",
                Long.class, id)).isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from business_locations where business_id = ?",
                Long.class, id)).isEqualTo(1);
        assertThat(jdbc.queryForObject("""
                select count(*) from audit_logs where target_id = ? and actor_user_id = ?
                and target_type = 'BUSINESS' and action = 'BUSINESS_SOFT_DELETED'
                """, Long.class, id, userId(subject))).isEqualTo(1);
        sendDelete(token, id, 1).andExpect(status().isNotFound());
    }

    @Test
    void rollsBackIdentityAndListingWhenHistoryPersistenceFails() throws Exception {
        String subject = UUID.randomUUID().toString();
        String token = accessToken(subject);
        long before = businesses.count();
        long beforeLocations = jdbc.queryForObject("select count(*) from business_locations", Long.class);
        long beforeCategories = jdbc.queryForObject("select count(*) from business_categories", Long.class);
        doAnswer(invocation -> jdbc.queryForObject("select 1 / 0", Integer.class)).when(history).save(any());

        assertThatThrownBy(() -> sendCreate(token, createBody(listing(food, "Surrey"), true, POLICY)))
                .hasStackTraceContaining("division by zero");
        assertThat(identityCount(subject)).isZero();
        assertThat(businesses.count()).isEqualTo(before);
        assertThat(jdbc.queryForObject("select count(*) from business_locations", Long.class)).isEqualTo(beforeLocations);
        assertThat(jdbc.queryForObject("select count(*) from business_categories", Long.class)).isEqualTo(beforeCategories);
    }

    @Test
    void ownerReadsOnlyTheirLiveListingsAndTheCurrentVersion() throws Exception {
        String owner = accessToken(UUID.randomUUID().toString());
        String other = accessToken(UUID.randomUUID().toString());
        UUID id = create(owner);
        mvc.perform(get(API)).andExpect(status().isUnauthorized());
        mvc.perform(get(API).header("Authorization", "Bearer " + other))
                .andExpect(status().isOk()).andExpect(jsonPath("$").isEmpty());
        mvc.perform(get(API + "/" + id).header("Authorization", "Bearer " + other))
                .andExpect(status().isNotFound());
        mvc.perform(get(API).header("Authorization", "Bearer " + owner))
                .andExpect(status().isOk()).andExpect(jsonPath("$[0].business.id").value(id.toString()));
        sendUpdate(owner, id, listing(food, "Burnaby"), 0).andExpect(status().isOk());
        mvc.perform(get(API + "/" + id).header("Authorization", "Bearer " + owner))
                .andExpect(status().isOk()).andExpect(jsonPath("$.version").value(1))
                .andExpect(jsonPath("$.business.status").value("PENDING"));
        mvc.perform(get("/api/businesses/" + id)).andExpect(status().isNotFound());
        sendDelete(owner, id, 1).andExpect(status().isNoContent());
        mvc.perform(get(API + "/" + id).header("Authorization", "Bearer " + owner))
                .andExpect(status().isNotFound());
    }

    @Test
    void moderationRequiresTheVerifiedGroupAndRejectsLegacyBypasses() throws Exception {
        String owner = accessToken(UUID.randomUUID().toString());
        UUID id = create(owner);
        String consumer = accessToken(UUID.randomUUID().toString());
        String moderator = moderator(UUID.randomUUID().toString());
        mvc.perform(get(ADMIN)).andExpect(status().isUnauthorized());
        mvc.perform(put(ADMIN + "/" + id + "/approve")).andExpect(status().isUnauthorized());
        mvc.perform(get(ADMIN).header("Authorization", "Bearer " + owner)).andExpect(status().isForbidden());
        moderate(owner, id, "approve", 0, null).andExpect(status().isForbidden());
        moderate(consumer, id, "approve", 0, null).andExpect(status().isForbidden());
        String malformedGroup = token(KEY, ISSUER, CLIENT, "access", UUID.randomUUID().toString(),
                Instant.now().plusSeconds(600), GROUP);
        moderate(malformedGroup, id, "approve", 0, null).andExpect(status().isForbidden());
        mvc.perform(put("/api/businesses/B001/approve").header("Authorization", "Bearer " + moderator))
                .andExpect(status().isForbidden());
        mvc.perform(get(ADMIN).header("Authorization", "Bearer " + moderator))
                .andExpect(status().isOk()).andExpect(jsonPath("$[?(@.business.id == '%s')]", id).isNotEmpty());
    }

    @Test
    void moderationAppliesValidTransitionsAndRecordsHistoryAndAudit() throws Exception {
        String owner = accessToken(UUID.randomUUID().toString());
        String subject = UUID.randomUUID().toString();
        String moderator = moderator(subject);
        UUID id = create(owner);
        UUID rejectedId = create(owner);
        UUID deletedId = create(owner);
        sendDelete(owner, deletedId, 0).andExpect(status().isNoContent());

        moderate(moderator, id, "approve", 0, null).andExpect(status().isOk())
                .andExpect(jsonPath("$.business.status").value("APPROVED"))
                .andExpect(jsonPath("$.version").value(1));
        assertThat(businesses.findPublicById(id)).isPresent();
        moderate(moderator, id, "suspend", 1, "Incorrect contact details").andExpect(status().isOk())
                .andExpect(jsonPath("$.business.status").value("SUSPENDED"));
        assertThat(businesses.findPublicById(id)).isEmpty();
        sendUpdate(owner, id, listing(food, "Burnaby"), 2).andExpect(status().isConflict());
        moderate(moderator, id, "reinstate", 2, null).andExpect(status().isOk())
                .andExpect(jsonPath("$.version").value(3));
        assertThat(businesses.findPublicById(id)).isPresent();
        moderate(moderator, rejectedId, "reject", 0, "Insufficient details").andExpect(status().isOk());
        assertThat(businesses.findPublicById(rejectedId)).isEmpty();
        mvc.perform(get(ADMIN).header("Authorization", "Bearer " + moderator))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.business.id == '%s')]", deletedId).isEmpty())
                .andExpect(jsonPath("$[?(@.business.id == '%s')]", rejectedId).isEmpty())
                .andExpect(jsonPath("$[?(@.business.id == '%s')]", id).isEmpty());

        UUID actor = userId(subject);
        assertTransition(id, actor, "PENDING", "APPROVED", 1, null, "BUSINESS_APPROVED");
        assertTransition(id, actor, "APPROVED", "SUSPENDED", 2, "Incorrect contact details", "BUSINESS_SUSPENDED");
        assertTransition(id, actor, "SUSPENDED", "APPROVED", 3, null, "BUSINESS_REINSTATED");
        assertTransition(rejectedId, actor, "PENDING", "REJECTED", 1, "Insufficient details", "BUSINESS_REJECTED");
        assertThat(jdbc.queryForObject("""
                select b.status_changed_at > b.created_at and b.status_changed_at <= h.occurred_at
                from businesses b join business_status_history h on h.business_id = b.id
                and h.business_version = b.version where b.id = ?
                """, Boolean.class, id)).isTrue();
    }

    @Test
    void moderationRejectsInvalidTransitionsReasonsVersionsAndMissingListings() throws Exception {
        String owner = accessToken(UUID.randomUUID().toString());
        String moderator = moderator(UUID.randomUUID().toString());
        UUID id = create(owner);
        UUID deletedId = create(owner);
        sendDelete(owner, deletedId, 0).andExpect(status().isNoContent());

        moderate(moderator, id, "reject", 0, null).andExpect(status().isBadRequest());
        moderate(moderator, id, "suspend", 0, "   ").andExpect(status().isBadRequest());
        moderate(moderator, id, "suspend", 0, "Required reason").andExpect(status().isConflict());
        moderate(moderator, id, "reinstate", 0, null).andExpect(status().isConflict());
        moderate(moderator, id, "approve", 1, null).andExpect(status().isConflict());
        moderate(moderator, deletedId, "approve", 1, null).andExpect(status().isNotFound());
        moderate(moderator, UUID.randomUUID(), "approve", 0, null).andExpect(status().isNotFound());
        moderate(moderator, id, "approve", 0, null).andExpect(status().isOk());
        moderate(moderator, id, "approve", 1, null).andExpect(status().isConflict());
        moderate(moderator, id, "suspend", 1, null).andExpect(status().isBadRequest());
    }

    @Test
    void moderationRevalidatesPublicationAndDeniesAccountsBeingDeleted() throws Exception {
        UUID id = create(accessToken(UUID.randomUUID().toString()));
        String subject = UUID.randomUUID().toString();
        String moderator = moderator(subject);
        jdbc.update("update business_locations set region = null where business_id = ?", id);
        moderate(moderator, id, "approve", 0, null).andExpect(status().isConflict());
        assertThat(businesses.findPublicById(id)).isEmpty();

        moderate(moderator, id, "reject", 0, "Missing region").andExpect(status().isOk());
        jdbc.update("update users set deletion_started_at = now() where id = ?", userId(subject));
        mvc.perform(get(ADMIN).header("Authorization", "Bearer " + moderator)).andExpect(status().isForbidden());
        moderate(moderator, id, "approve", 1, null).andExpect(status().isForbidden());
    }

    @Test
    void moderationRollsBackStatusHistoryAndIdentityWhenAuditPersistenceFails() throws Exception {
        UUID id = create(accessToken(UUID.randomUUID().toString()));
        String subject = UUID.randomUUID().toString();
        String moderator = moderator(subject);
        doAnswer(invocation -> {
            history.flush();
            return jdbc.queryForObject("select 1 / 0", Integer.class);
        }).when(audit).save(any());

        assertThatThrownBy(() -> moderate(moderator, id, "approve", 0, null))
                .hasStackTraceContaining("division by zero");
        assertThat(businesses.findPublicById(id)).isEmpty();
        assertThat(businesses.findById(id).orElseThrow().getVersion()).isZero();
        assertThat(jdbc.queryForObject("select count(*) from business_status_history where business_id = ?",
                Long.class, id)).isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from audit_logs where target_id = ?", Long.class, id)).isZero();
        assertThat(identityCount(subject)).isZero();
    }

    @Test
    void moderationAllowsOnlyOneOfTwoCompetingDecisions() throws Exception {
        UUID id = create(accessToken(UUID.randomUUID().toString()));
        String firstModerator = moderator(UUID.randomUUID().toString());
        String secondModerator = moderator(UUID.randomUUID().toString());
        var ready = new CountDownLatch(2);
        var start = new CountDownLatch(1);
        try (var executor = Executors.newFixedThreadPool(2)) {
            var first = executor.submit(() -> competingDecision(ready, start, firstModerator, id, "approve", null));
            var second = executor.submit(() -> competingDecision(ready, start, secondModerator, id, "reject",
                    "Insufficient detail"));
            assertThat(ready.await(5, TimeUnit.SECONDS)).isTrue();
            start.countDown();
            assertThat(new Integer[] {first.get(15, TimeUnit.SECONDS), second.get(15, TimeUnit.SECONDS)})
                    .containsExactlyInAnyOrder(200, 409);
        }
        assertThat(businesses.findById(id).orElseThrow().getVersion()).isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from business_status_history where business_id = ?",
                Long.class, id)).isEqualTo(2);
        assertThat(jdbc.queryForObject("select count(*) from audit_logs where target_id = ?", Long.class, id))
                .isEqualTo(1);
    }

    @Test
    void moderationReturnsConsentedMaterialEditsToReviewAndRequiresFreshApproval() throws Exception {
        String ownerSubject = UUID.randomUUID().toString();
        String owner = accessToken(ownerSubject);
        String moderator = moderator(UUID.randomUUID().toString());
        UUID id = create(owner);
        var originalConsent = businesses.findById(id).orElseThrow().getPublicationConsentedAt();
        moderate(moderator, id, "approve", 0, null).andExpect(status().isOk());

        sendUpdate(owner, id, listing(food, "Surrey"), 1, false).andExpect(status().isOk())
                .andExpect(jsonPath("$.version").value(1));
        assertThat(businesses.findPublicById(id)).isPresent();
        sendUpdate(owner, id, listing(food, "Burnaby"), 1, false).andExpect(status().isConflict());
        sendUpdate(owner, id, listing(food, "Burnaby"), 1).andExpect(status().isOk())
                .andExpect(jsonPath("$.business.status").value("PENDING"))
                .andExpect(jsonPath("$.version").value(2));
        assertThat(businesses.findPublicById(id)).isEmpty();
        mvc.perform(get("/api/businesses/" + id)).andExpect(status().isNotFound());
        assertThat(businesses.findById(id).orElseThrow().getPublicationConsentedAt()).isAfter(originalConsent);
        assertTransition(id, userId(ownerSubject), "APPROVED", "PENDING", 2, null, "BUSINESS_RETURNED_FOR_REVIEW");
        mvc.perform(get(ADMIN).header("Authorization", "Bearer " + moderator))
                .andExpect(status().isOk()).andExpect(jsonPath("$[?(@.business.id == '%s')]", id).isNotEmpty());
        moderate(moderator, id, "approve", 2, null).andExpect(status().isOk())
                .andExpect(jsonPath("$.business.city").value("Burnaby"));
        mvc.perform(get("/api/businesses/" + id)).andExpect(status().isOk())
                .andExpect(jsonPath("$.city").value("Burnaby"));
        assertThat(businesses.findPublicById(id)).isPresent();
    }

    private int competingDecision(CountDownLatch ready, CountDownLatch start, String moderator, UUID id,
                                  String action, String reason) throws Exception {
        ready.countDown();
        assertThat(start.await(5, TimeUnit.SECONDS)).isTrue();
        return moderate(moderator, id, action, 0, reason).andReturn().getResponse().getStatus();
    }

    private void assertTransition(UUID id, UUID actor, String from, String to, long version, String reason,
                                  String auditAction) {
        assertThat(jdbc.queryForObject("""
                select count(*) from business_status_history where business_id = ? and actor_user_id = ?
                and from_status = ? and to_status = ? and business_version = ?
                and reason is not distinct from cast(? as text)
                """, Long.class, id, actor, from, to, version, reason)).isEqualTo(1);
        assertThat(jdbc.queryForObject("""
                select count(*) from audit_logs where target_id = ? and actor_user_id = ?
                and target_type = 'BUSINESS' and outcome = 'SUCCESS' and action = ?
                """, Long.class, id, actor, auditAction)).isEqualTo(1);
    }

    private String moderator(String subject) throws Exception {
        return token(KEY, ISSUER, CLIENT, "access", subject, Instant.now().plusSeconds(600), List.of(GROUP));
    }

    private ResultActions moderate(String token, UUID id, String action, long version, String reason) throws Exception {
        var decision = new LinkedHashMap<String, Object>();
        decision.put("expectedVersion", version);
        decision.put("reason", reason);
        decision.put("actorId", UUID.randomUUID());
        return mvc.perform(put(ADMIN + "/" + id + "/" + action).header("Authorization", "Bearer " + token)
                .contentType("application/json").content(json.writeValueAsString(decision)));
    }

    private UUID create(String token) throws Exception {
        String body = sendCreate(token, createBody(listing(food, "Surrey"), true, POLICY))
                .andExpect(status().isCreated()).andExpect(jsonPath("$.version").value(0))
                .andExpect(jsonPath("$.business.status").value(BusinessStatus.PENDING.name()))
                .andReturn().getResponse().getContentAsString();
        return UUID.fromString(json.readTree(body).path("business").path("id").asText());
    }

    private ResultActions sendCreate(String token, Map<String, ?> payload) throws Exception {
        var request = post(API).contentType("application/json").content(json.writeValueAsString(payload));
        if (token != null) {
            request.header("Authorization", "Bearer " + token);
        }
        return mvc.perform(request);
    }

    private ResultActions sendUpdate(String token, UUID id, Map<String, Object> listing, long version)
            throws Exception {
        return sendUpdate(token, id, listing, version, true);
    }

    private ResultActions sendUpdate(String token, UUID id, Map<String, Object> listing, long version,
                                     boolean consent) throws Exception {
        return mvc.perform(put(API + "/" + id).header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(json.writeValueAsString(Map.of("listing", listing, "expectedVersion", version,
                        "publicationConsent", consent, "publicationPolicyVersion", POLICY))));
    }

    private ResultActions sendDelete(String token, UUID id, long version) throws Exception {
        return mvc.perform(delete(API + "/" + id).header("Authorization", "Bearer " + token)
                .param("expectedVersion", Long.toString(version)));
    }

    private Map<String, Object> listing(UUID category, String city) {
        return new LinkedHashMap<>(Map.of("name", "Owner listing", "categoryId", category, "city", city,
                "region", "BC", "countryCode", "CA", "email", "owner@example.test"));
    }

    private Map<String, Object> createBody(Map<String, Object> listing, boolean consent, String policy) {
        return Map.of("listing", listing, "publicationConsent", consent, "publicationPolicyVersion", policy);
    }

    private long identityCount(String subject) {
        return jdbc.queryForObject("select count(*) from users where cognito_issuer = ? and cognito_subject = ?",
                Long.class, ISSUER, subject);
    }

    private UUID userId(String subject) {
        return jdbc.queryForObject("select id from users where cognito_issuer = ? and cognito_subject = ?",
                UUID.class, ISSUER, subject);
    }

    private static JwtDecoder testDecoder() throws Exception {
        var decoder = NimbusJwtDecoder.withPublicKey(KEY.toRSAPublicKey()).build();
        decoder.setJwtValidator(OwnerWriteConfig.accessTokenValidator(ISSUER, CLIENT));
        return decoder;
    }

    private static RSAKey key() {
        try {
            return new RSAKeyGenerator(2048).generate();
        } catch (Exception failure) {
            throw new IllegalStateException(failure);
        }
    }

    private String accessToken(String subject) throws Exception {
        return token(KEY, ISSUER, CLIENT, "access", subject, Instant.now().plusSeconds(600));
    }

    private String token(RSAKey key, String issuer, String client, String use, String subject, Instant expires)
            throws Exception {
        return token(key, issuer, client, use, subject, expires, List.of());
    }

    private String token(RSAKey key, String issuer, String client, String use, String subject, Instant expires,
                         Object groups) throws Exception {
        var claims = new JWTClaimsSet.Builder().issuer(issuer).subject(subject).claim("client_id", client)
                .claim("token_use", use).claim("cognito:groups", groups);
        if (expires != null) {
            claims.expirationTime(java.util.Date.from(expires));
        }
        var jwt = new SignedJWT(new JWSHeader.Builder(JWSAlgorithm.RS256).type(JOSEObjectType.JWT).build(),
                claims.build());
        jwt.sign(new RSASSASigner(key));
        return jwt.serialize();
    }
}
