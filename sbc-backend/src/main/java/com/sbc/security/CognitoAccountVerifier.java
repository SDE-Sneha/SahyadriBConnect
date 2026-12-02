package com.sbc.security;

import java.net.URI;
import java.net.http.HttpClient;
import java.time.Duration;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.ObjectMapper;

@Component
@Profile("!prod")
@ConditionalOnProperty(name = "sbc.owner-writes.enabled", havingValue = "true")
public class CognitoAccountVerifier {

    private final RestClient client;
    private final URI endpoint;
    private final ObjectMapper json;

    @Autowired
    public CognitoAccountVerifier(@Value("${sbc.cognito.issuer}") String issuer, ObjectMapper json) {
        this(URI.create(issuer).resolve("/"), json, defaultClient());
    }

    CognitoAccountVerifier(URI endpoint, ObjectMapper json, RestClient client) {
        this.endpoint = endpoint;
        this.json = json;
        this.client = client;
    }

    private static RestClient defaultClient() {
        var factory = new JdkClientHttpRequestFactory(HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(3)).build());
        factory.setReadTimeout(Duration.ofSeconds(5));
        return RestClient.builder().requestFactory(factory).build();
    }

    public void requireActiveAccount(Jwt jwt) {
        GetUserResponse response;
        try {
            String body = client.post().uri(endpoint)
                    .header("X-Amz-Target", "AWSCognitoIdentityProviderService.GetUser")
                    .contentType(MediaType.parseMediaType("application/x-amz-json-1.1"))
                    .body(json.writeValueAsString(Map.of("AccessToken", jwt.getTokenValue())))
                    .retrieve().body(String.class);
            response = body == null ? null : json.readValue(body, GetUserResponse.class);
        } catch (RestClientResponseException failure) {
            if (failure.getStatusCode().value() == 400 || failure.getStatusCode().value() == 403) {
                throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Cognito account could not be verified");
            }
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Cognito verification unavailable");
        } catch (RestClientException | JacksonException failure) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Cognito verification unavailable");
        }
        if (response == null || response.UserAttributes() == null || response.UserAttributes().stream()
                .noneMatch(attribute -> "sub".equals(attribute.Name()) && jwt.getSubject().equals(attribute.Value()))) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Cognito account could not be verified");
        }
    }

    private record GetUserResponse(List<Attribute> UserAttributes) {}
    private record Attribute(String Name, String Value) {}
}
