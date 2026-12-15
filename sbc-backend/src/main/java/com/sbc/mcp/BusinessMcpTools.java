package com.sbc.mcp;

import java.util.List;

import com.sbc.model.Business;
import com.sbc.persistence.PostgresBusinessReader;
import org.springframework.ai.mcp.annotation.McpTool;
import org.springframework.ai.mcp.annotation.McpToolParam;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

@Component
@Profile("(local | test) & !prod")
@ConditionalOnProperty(name = "spring.ai.mcp.server.enabled", havingValue = "true")
public class BusinessMcpTools {

    private final PostgresBusinessReader businesses;

    public BusinessMcpTools(PostgresBusinessReader businesses) {
        this.businesses = businesses;
    }

    @McpTool(name = "get_business", description = "Get an approved business by its UUID")
    public Business getBusiness(String id) {
        return businesses.getPublicBusiness(id);
    }

    @McpTool(name = "search_businesses", description = "Search approved businesses by optional category and city. "
            + "When both filters are supplied, both must match.")
    public List<Business> searchBusinesses(@McpToolParam(required = false) String category,
                                          @McpToolParam(required = false) String city) {
        return businesses.findPublicBusinesses(category, city);
    }

    @McpTool(name = "get_businesses_by_category", description = "Find approved businesses in a category")
    public List<Business> getBusinessesByCategory(String category) {
        return businesses.findPublicBusinesses(category, null);
    }

    @McpTool(name = "get_businesses_by_city", description = "Find approved businesses in a city")
    public List<Business> getBusinessesByCity(String city) {
        return businesses.findPublicBusinesses(null, city);
    }
}
