package com.sbc.config;

import java.net.URI;
import java.time.Instant;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.util.Assert;

@Configuration(proxyBeanMethods = false)
@Profile("!prod")
@ConditionalOnProperty(name = "sbc.owner-writes.enabled", havingValue = "true")
public class OwnerWriteConfig {

    @Bean
    JwtDecoder ownerJwtDecoder(@Value("${sbc.cognito.issuer}") String issuer,
                               @Value("${sbc.cognito.client-id}") String clientId) {
        URI uri = URI.create(issuer);
        Assert.isTrue("https".equals(uri.getScheme()) && uri.getHost() != null
                && uri.getUserInfo() == null && uri.getQuery() == null && uri.getFragment() == null
                && issuer.length() <= 255,
                "Cognito issuer must be an HTTPS URL");
        Assert.hasText(clientId, "Cognito app client ID is required");
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withJwkSetUri(issuer + "/.well-known/jwks.json").build();
        decoder.setJwtValidator(accessTokenValidator(issuer, clientId));
        return decoder;
    }

    static OAuth2TokenValidator<Jwt> accessTokenValidator(String issuer, String clientId) {
        return new DelegatingOAuth2TokenValidator<>(JwtValidators.createDefaultWithIssuer(issuer), jwt -> {
            String subject = jwt.getSubject();
            if ("access".equals(jwt.getClaims().get("token_use"))
                    && clientId.equals(jwt.getClaims().get("client_id"))
                    && jwt.getExpiresAt() != null && jwt.getExpiresAt().isAfter(Instant.now())
                    && subject != null && !subject.isBlank()
                    && subject.length() <= 255 && !clientId.equals(subject)) {
                return OAuth2TokenValidatorResult.success();
            }
            return OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token"));
        });
    }
}
