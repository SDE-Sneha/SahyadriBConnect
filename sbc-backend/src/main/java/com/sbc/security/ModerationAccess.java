package com.sbc.security;

import java.util.List;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Component;

@Component
public class ModerationAccess {

    private final String group;

    public ModerationAccess(@Value("${sbc.cognito.moderator-group:}") String group) {
        this.group = group;
    }

    public boolean permits(Jwt jwt) {
        return jwt != null && !group.isBlank()
                && jwt.getClaims().get("cognito:groups") instanceof List<?> groups
                && groups.contains(group);
    }
}
