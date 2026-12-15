package com.sbc.mcp;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

import com.sbc.PostgresIntegrationTest;
import com.sbc.model.BusinessStatus;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.BusinessJpaRepository;
import com.sbc.persistence.repository.BusinessLocationJpaRepository;
import com.sbc.persistence.repository.CategoryJpaRepository;
import com.sbc.persistence.repository.UserJpaRepository;
import io.modelcontextprotocol.client.McpClient;
import io.modelcontextprotocol.client.McpSyncClient;
import io.modelcontextprotocol.client.transport.HttpClientStreamableHttpTransport;
import io.modelcontextprotocol.spec.McpSchema;
import jakarta.servlet.Filter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.context.TestPropertySource;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.context.WebApplicationContext;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.setup.MockMvcBuilders.webAppContextSetup;

@PostgresIntegrationTest
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@TestPropertySource(properties = "spring.ai.mcp.server.enabled=true")
class BusinessMcpIntegrationTest {

    @LocalServerPort
    private int port;

    @Autowired
    private PlatformTransactionManager transactions;

    @Autowired
    private BusinessJpaRepository businesses;

    @Autowired
    private BusinessLocationJpaRepository locations;

    @Autowired
    private CategoryJpaRepository categories;

    @Autowired
    private UserJpaRepository users;

    @Autowired
    private ObjectMapper json;

    @Autowired
    private WebApplicationContext context;

    @Autowired
    @Qualifier("springSecurityFilterChain")
    private Filter security;

    @Test
    void registersAndExecutesOnlyTheFourPublicReadToolsOverStreamableHttp() throws Exception {
        var fixtures = new TransactionTemplate(transactions).execute(status -> {
            UserEntity owner = users.save(new UserEntity("https://cognito.example.test/pool",
                    UUID.randomUUID().toString(), null));
            return Map.of(
                    "approved", listing(owner, "Surrey", BusinessStatus.APPROVED, false),
                    "pending", listing(owner, "Surrey", BusinessStatus.PENDING, false),
                    "rejected", listing(owner, "Surrey", BusinessStatus.REJECTED, false),
                    "suspended", listing(owner, "Surrey", BusinessStatus.SUSPENDED, false),
                    "deleted", listing(owner, "Surrey", BusinessStatus.APPROVED, true),
                    "differentCity", listing(owner, "Burnaby", BusinessStatus.APPROVED, false));
        });

        String baseUrl = "http://127.0.0.1:" + port;
        var transport = HttpClientStreamableHttpTransport.builder(baseUrl).build();
        try (var client = McpClient.sync(transport).requestTimeout(Duration.ofSeconds(10)).build();
             var http = HttpClient.newHttpClient()) {
            assertThat(client.initialize()).isNotNull();
            assertThat(client.listTools().tools()).extracting(McpSchema.Tool::name).containsExactlyInAnyOrder(
                    "get_business", "search_businesses", "get_businesses_by_category", "get_businesses_by_city");
            String approved = fixtures.get("approved").toString();
            JsonNode detail = tool(client, "get_business", Map.of("id", approved));
            assertThat(detail).isEqualTo(rest(http, baseUrl + "/api/businesses/" + approved));

            JsonNode byBoth = tool(client, "search_businesses", Map.of("city", "sUrReY", "category", "food & catering"));
            assertThat(byBoth).isEqualTo(rest(http, baseUrl + "/api/businesses?city=sUrReY&category=food%20%26%20catering"));
            assertThat(byBoth.size()).isEqualTo(1);
            assertThat(byBoth.get(0).path("id").asText()).isEqualTo(approved);
            assertThat(tool(client, "search_businesses", Map.of())).isEqualTo(rest(http, baseUrl + "/api/businesses"));
            assertThat(tool(client, "search_businesses", Map.of("city", " Surrey")).isEmpty()).isTrue();
            assertThat(tool(client, "get_businesses_by_category", Map.of("category", "food & catering")))
                    .isEqualTo(rest(http, baseUrl + "/api/businesses?category=food%20%26%20catering"));
            assertThat(tool(client, "get_businesses_by_city", Map.of("city", "Surrey")))
                    .isEqualTo(rest(http, baseUrl + "/api/businesses?city=Surrey"));

            for (String hidden : new String[] {"pending", "rejected", "suspended", "deleted"}) {
                assertThat(client.callTool(new McpSchema.CallToolRequest("get_business",
                        Map.of("id", fixtures.get(hidden).toString()))).isError()).isTrue();
            }
            assertThat(client.callTool(new McpSchema.CallToolRequest("get_business", Map.of("id", "B001"))).isError())
                    .isTrue();
        }
    }

    @Test
    void rejectsMcpFromNonLoopbackEvenWithForwardedLoopback() throws Exception {
        webAppContextSetup(context).addFilters(security).build().perform(post("/mcp")
                        .with(request -> {
                            request.setRemoteAddr("192.0.2.9");
                            return request;
                        }).header("X-Forwarded-For", "127.0.0.1"))
                .andExpect(status().isForbidden());
    }

    @Test
    void rejectsNonLocalHostHeadersEvenWhenThePeerIsLoopback() throws Exception {
        webAppContextSetup(context).addFilters(security).build().perform(post("/mcp")
                        .with(request -> {
                            request.setRemoteAddr("127.0.0.1");
                            request.setServerName("remote.example.test");
                            return request;
                        }))
                .andExpect(status().isForbidden());
    }

    private UUID listing(UserEntity owner, String city, BusinessStatus status, boolean deleted) {
        var business = new BusinessEntity(owner, "MCP listing", Instant.now(), "test-policy");
        business.setEmail("business@example.test");
        business.changeStatus(status);
        business.addCategory(categories.findBySlug("food-catering").orElseThrow());
        if (deleted) {
            business.markDeleted();
        }
        businesses.save(business);
        locations.save(business.addLocation("CA", "BC", city, true));
        return business.getId();
    }

    private JsonNode tool(McpSyncClient client, String name, Map<String, Object> arguments) {
        var result = client.callTool(new McpSchema.CallToolRequest(name, arguments));
        assertThat(result.isError()).isNotEqualTo(true);
        assertThat(result.content()).hasSize(1);
        return json.readTree(((McpSchema.TextContent) result.content().getFirst()).text());
    }

    private JsonNode rest(HttpClient http, String uri) throws Exception {
        var response = http.send(HttpRequest.newBuilder(URI.create(uri)).timeout(Duration.ofSeconds(10)).build(),
                HttpResponse.BodyHandlers.ofString());
        assertThat(response.statusCode()).isEqualTo(200);
        return json.readTree(response.body());
    }
}
