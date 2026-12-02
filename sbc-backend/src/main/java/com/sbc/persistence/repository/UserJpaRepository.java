package com.sbc.persistence.repository;

import java.util.Optional;
import java.util.UUID;

import com.sbc.persistence.entity.UserEntity;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserJpaRepository extends JpaRepository<UserEntity, UUID> {

    boolean existsByCognitoIssuerAndCognitoSubjectAndDeletionStartedAtIsNotNull(String issuer, String subject);

    @Modifying
    @Query(value = """
            insert into users (cognito_issuer, cognito_subject) values (:issuer, :subject)
            on conflict (cognito_issuer, cognito_subject) do nothing
            """, nativeQuery = true)
    void insertIdentityIfAbsent(@Param("issuer") String issuer, @Param("subject") String subject);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from UserEntity u where u.cognitoIssuer = :issuer and u.cognitoSubject = :subject")
    Optional<UserEntity> findForUpdate(@Param("issuer") String issuer, @Param("subject") String subject);
}
