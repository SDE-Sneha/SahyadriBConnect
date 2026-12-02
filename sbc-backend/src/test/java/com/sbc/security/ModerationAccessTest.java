package com.sbc.security;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.security.oauth2.jwt.Jwt;

import static org.assertj.core.api.Assertions.assertThat;

class ModerationAccessTest {

    @Test
    void failsClosedWhenTheDeploymentHasNoConfiguredModeratorGroup() {
        Jwt jwt = Jwt.withTokenValue("test-token").header("alg", "RS256")
                .claim("cognito:groups", List.of("test-moderators", "")).build();

        assertThat(new ModerationAccess("").permits(jwt)).isFalse();
        assertThat(new ModerationAccess(" ").permits(jwt)).isFalse();
        assertThat(new ModerationAccess("Test-Moderators").permits(jwt)).isFalse();
        assertThat(new ModerationAccess("test-moderators").permits(jwt)).isTrue();
    }
}
