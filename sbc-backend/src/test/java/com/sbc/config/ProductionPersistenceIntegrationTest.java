package com.sbc.config;

import java.time.Instant;
import java.util.UUID;

import com.sbc.PostgresIntegrationTest;
import com.sbc.SbcBackendApplication;
import com.sbc.mcp.BusinessMcpTools;
import com.sbc.model.BusinessStatus;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.BusinessJpaRepository;
import com.sbc.persistence.repository.BusinessLocationJpaRepository;
import com.sbc.persistence.repository.CategoryJpaRepository;
import com.sbc.persistence.repository.UserJpaRepository;
import jakarta.servlet.Filter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.builder.SpringApplicationBuilder;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.test.context.TestPropertySource;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.context.WebApplicationContext;
import org.testcontainers.postgresql.PostgreSQLContainer;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.setup.MockMvcBuilders.webAppContextSetup;

@PostgresIntegrationTest
@TestPropertySource(properties = "sbc.test.fixture=production-restart")
class ProductionPersistenceIntegrationTest {

    @Autowired
    private PostgreSQLContainer postgres;

    @Test
    void productionKeepsTheSameListingAcrossRestartsAndHasNoLegacyFallback() throws Exception {
        UUID id;
        try (var first = productionContext(postgres.getJdbcUrl())) {
            id = insertListing(first);
            verifyProductionRead(first, id);
        }
        try (var restarted = productionContext(postgres.getJdbcUrl())) {
            verifyProductionRead(restarted, id);
            assertThat(restarted.getBeanFactory().getBeanNamesForType(BusinessJpaRepository.class)).hasSize(1);
            assertThat(restarted.getBeanFactory().getBeanDefinitionNames())
                    .doesNotContain("inMemoryBusinessRepository", "s3BusinessRepository", "businessService");
            assertThat(restarted.getBeansOfType(BusinessMcpTools.class)).isEmpty();

            var mvc = webAppContextSetup((WebApplicationContext) restarted)
                    .addFilters(restarted.getBean("springSecurityFilterChain", Filter.class)).build();
            mvc.perform(post("/api/owner/businesses")).andExpect(status().isForbidden());
            mvc.perform(post("/mcp")).andExpect(status().isForbidden());
        }
    }

    @Test
    void productionFailsToStartWithoutRequiredDatasourceConfiguration() {
        assertThatThrownBy(() -> {
            try (var ignored = productionContext("")) {
                // The application must fail before serving requests.
            }
        }).hasStackTraceContaining("Production requires spring.datasource.url");
    }

    private ConfigurableApplicationContext productionContext(String datasourceUrl) {
        return new SpringApplicationBuilder(SbcBackendApplication.class)
                .profiles("prod")
                .run("--server.port=0", "--spring.datasource.url=" + datasourceUrl,
                        "--spring.datasource.username=" + postgres.getUsername(),
                        "--spring.datasource.password=" + postgres.getPassword(),
                        "--sbc.owner-writes.enabled=true", "--spring.ai.mcp.server.enabled=true");
    }

    private UUID insertListing(ConfigurableApplicationContext context) {
        return new TransactionTemplate(context.getBean(PlatformTransactionManager.class)).execute(status -> {
            UserEntity owner = context.getBean(UserJpaRepository.class).save(new UserEntity(
                    "https://cognito.example.test/pool", UUID.randomUUID().toString(), null));
            var business = new BusinessEntity(owner, "Restart verification", Instant.now(), "test-policy");
            business.setEmail("restart@example.test");
            business.addCategory(context.getBean(CategoryJpaRepository.class)
                    .findBySlug("professional-services").orElseThrow());
            business.changeStatus(BusinessStatus.APPROVED);
            context.getBean(BusinessJpaRepository.class).save(business);
            context.getBean(BusinessLocationJpaRepository.class)
                    .save(business.addLocation("CA", "BC", "Vancouver", true));
            return business.getId();
        });
    }

    private void verifyProductionRead(ConfigurableApplicationContext context, UUID id) throws Exception {
        webAppContextSetup((WebApplicationContext) context)
                .addFilters(context.getBean("springSecurityFilterChain", Filter.class)).build()
                .perform(get("/api/businesses/{id}", id)).andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(id.toString()))
                .andExpect(jsonPath("$.name").value("Restart verification"));
    }
}
