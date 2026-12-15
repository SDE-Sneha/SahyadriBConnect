package com.sbc.security;

import java.util.Optional;

import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.UserJpaRepository;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class AuthenticatedUserResolver {

    private final UserJpaRepository users;

    public AuthenticatedUserResolver(UserJpaRepository users) {
        this.users = users;
    }

    public Optional<UserEntity> findAvailableForRead(Jwt verifiedJwt) {
        return users.findByCognitoIssuerAndCognitoSubject(verifiedJwt.getIssuer().toString(),
                verifiedJwt.getSubject()).map(this::requireAvailable);
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public UserEntity resolve(Jwt verifiedJwt) {
        String issuer = verifiedJwt.getIssuer().toString();
        String subject = verifiedJwt.getSubject();
        users.insertIdentityIfAbsent(issuer, subject);
        UserEntity user = users.findForUpdate(issuer, subject).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.FORBIDDEN, "Account unavailable"));
        return requireAvailable(user);
    }

    private UserEntity requireAvailable(UserEntity user) {
        if (user.getDeletionStartedAt() != null || user.getDeletedAt() != null) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Account unavailable");
        }
        return user;
    }
}
