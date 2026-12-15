package com.sbc.config;

import java.net.InetAddress;

import com.sbc.security.ModerationAccess;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.context.annotation.Bean;
import org.springframework.http.HttpMethod;
import org.springframework.security.authorization.AuthorizationDecision;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher;
import org.springframework.security.web.util.matcher.OrRequestMatcher;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class SecurityConfig {

    @Bean
    SecurityFilterChain businessWrites(HttpSecurity http,
                                       @Qualifier("ownerJwtDecoder") ObjectProvider<JwtDecoder> jwtDecoders,
                                       ModerationAccess moderation, Environment environment,
                                       @Value("${spring.ai.mcp.server.enabled:false}") boolean mcpEnabled,
                                       @Value("${spring.ai.mcp.server.streamable-http.mcp-endpoint:/mcp}")
                                       String mcpEndpoint) {
        var paths = PathPatternRequestMatcher.withDefaults();
        var mcp = paths.matcher(mcpEndpoint);
        boolean allowLocalMcp = mcpEnabled && environment.acceptsProfiles(Profiles.of("(local | test) & !prod"));
        var owner = paths.matcher("/api/owner/businesses/**");
        var admin = paths.matcher("/api/admin/businesses/**");
        var legacy = new OrRequestMatcher(
                paths.matcher(HttpMethod.POST, "/api/businesses/**"),
                paths.matcher(HttpMethod.PUT, "/api/businesses/**"),
                paths.matcher(HttpMethod.DELETE, "/api/businesses/**"));
        JwtDecoder decoder = jwtDecoders.getIfAvailable();

        http.securityMatcher(new OrRequestMatcher(owner, admin, legacy, mcp))
                .cors(cors -> {})
                .csrf(csrf -> csrf.disable())
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> {
                    auth.requestMatchers(legacy).denyAll();
                    if (decoder != null) {
                        auth.requestMatchers(owner).authenticated()
                                .requestMatchers(admin).access((authentication, context) ->
                                        new AuthorizationDecision(authentication.get() instanceof JwtAuthenticationToken token
                                                && token.isAuthenticated() && moderation.permits(token.getToken())));
                    }
                    auth.requestMatchers(mcp).access((authentication, context) ->
                            new AuthorizationDecision(allowLocalMcp
                                    && isLoopback(context.getRequest().getRemoteAddr())
                                    && isLocalHost(context.getRequest().getServerName())));
                    auth.anyRequest().denyAll();
                });
        if (decoder != null) {
            http.oauth2ResourceServer(oauth -> oauth.jwt(jwt -> jwt.decoder(decoder)));
        }
        return http.build();
    }

    private static boolean isLocalHost(String hostname) {
        return "localhost".equalsIgnoreCase(hostname) || isLoopback(hostname);
    }

    private static boolean isLoopback(String address) {
        try {
            return InetAddress.ofLiteral(address).isLoopbackAddress();
        } catch (IllegalArgumentException invalid) {
            return false;
        }
    }

    @Bean
    public WebMvcConfigurer corsConfigurer() {
        return new WebMvcConfigurer() {

            @Override
            public void addCorsMappings(CorsRegistry registry) {
                registry.addMapping("/**")
                        .allowedOriginPatterns(
                                "http://localhost:*",
                                "http://127.0.0.1:*"
                        )
                        .allowedMethods(
                                "GET",
                                "POST",
                                "PUT",
                                "DELETE",
                                "OPTIONS"
                        )
                        .allowedHeaders("*");
            }
        };
    }
}