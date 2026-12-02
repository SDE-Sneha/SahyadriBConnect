package com.sbc.security;

import java.net.URI;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.json.JsonMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.content;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

class CognitoAccountVerifierTest {

    private static final URI ENDPOINT = URI.create("https://cognito.example.test/");
    private static final MediaType COGNITO_JSON = MediaType.parseMediaType("application/x-amz-json-1.1");

    private final RestClient.Builder client = RestClient.builder();
    private final MockRestServiceServer server = MockRestServiceServer.bindTo(client).build();
    private final CognitoAccountVerifier verifier =
            new CognitoAccountVerifier(ENDPOINT, JsonMapper.builder().build(), client.build());
    private final Jwt jwt = Jwt.withTokenValue("test-token").header("alg", "RS256").subject("owner").build();

    @Test
    void checksTheVerifiedSubjectAgainstCognitoGetUser() {
        server.expect(requestTo(ENDPOINT))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("X-Amz-Target", "AWSCognitoIdentityProviderService.GetUser"))
                .andExpect(content().contentTypeCompatibleWith(COGNITO_JSON))
                .andExpect(content().string("{\"AccessToken\":\"test-token\"}"))
                .andRespond(withSuccess("""
                        {"Username":"test","UserAttributes":[{"Name":"sub","Value":"owner"}]}
                        """, COGNITO_JSON));

        verifier.requireActiveAccount(jwt);
        server.verify();
    }

    @Test
    void failsClosedForMissingMatchingSubjectRejectedTokenAndUpstreamFailure() {
        server.expect(requestTo(ENDPOINT)).andRespond(withSuccess("""
                {"UserAttributes":[{"Name":"sub","Value":"other"}]}
                """, COGNITO_JSON));
        server.expect(requestTo(ENDPOINT)).andRespond(withStatus(HttpStatus.BAD_REQUEST));
        server.expect(requestTo(ENDPOINT)).andRespond(withStatus(HttpStatus.SERVICE_UNAVAILABLE));

        expectRejected(HttpStatus.FORBIDDEN);
        expectRejected(HttpStatus.FORBIDDEN);
        expectRejected(HttpStatus.SERVICE_UNAVAILABLE);
        server.verify();
    }

    private void expectRejected(HttpStatus status) {
        assertThatThrownBy(() -> verifier.requireActiveAccount(jwt))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        failure -> assertThat(failure.getStatusCode()).isEqualTo(status));
    }
}
