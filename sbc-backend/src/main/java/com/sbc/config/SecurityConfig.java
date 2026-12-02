package com.sbc.config;

import com.sbc.security.ModerationAccess;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Qualifier;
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
                                       ModerationAccess moderation) {
        var paths = PathPatternRequestMatcher.withDefaults();
        var owner = paths.matcher("/api/owner/businesses/**");
        var admin = paths.matcher("/api/admin/businesses/**");
        var legacy = new OrRequestMatcher(
                paths.matcher(HttpMethod.POST, "/api/businesses/**"),
                paths.matcher(HttpMethod.PUT, "/api/businesses/**"),
                paths.matcher(HttpMethod.DELETE, "/api/businesses/**"));
        JwtDecoder decoder = jwtDecoders.getIfAvailable();

        http.securityMatcher(new OrRequestMatcher(owner, admin, legacy))
                .cors(cors -> {})
                .csrf(csrf -> csrf.disable())
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> {
                    if (decoder != null) {
                        auth.requestMatchers(owner).authenticated()
                                .requestMatchers(admin).access((authentication, context) ->
                                        new AuthorizationDecision(authentication.get() instanceof JwtAuthenticationToken token
                                                && token.isAuthenticated() && moderation.permits(token.getToken())));
                    }
                    auth.anyRequest().denyAll();
                });
        if (decoder != null) {
            http.oauth2ResourceServer(oauth -> oauth.jwt(jwt -> jwt.decoder(decoder)));
        }
        return http.build();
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