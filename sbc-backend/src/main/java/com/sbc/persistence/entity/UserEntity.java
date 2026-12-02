
package com.sbc.persistence.entity;

import jakarta.persistence.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(
        name = "users",
        uniqueConstraints = {
                @UniqueConstraint(
                        name = "uq_users_cognito_identity",
                        columnNames = {
                                "cognito_issuer",
                                "cognito_subject"
                        }
                )
        }
)
public class UserEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @Column(name = "cognito_issuer", length = 255)
    private String cognitoIssuer;

    @Column(name = "cognito_subject", length = 255)
    private String cognitoSubject;

    @Column(name = "display_name", columnDefinition = "text")
    private String displayName;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Column(name = "deletion_started_at")
    private Instant deletionStartedAt;

    @Column(name = "deleted_at")
    private Instant deletedAt;

    protected UserEntity() {
    }

    public UserEntity(
            String cognitoIssuer,
            String cognitoSubject,
            String displayName) {

        this.cognitoIssuer = cognitoIssuer;
        this.cognitoSubject = cognitoSubject;
        this.displayName = displayName;
    }

    @PrePersist
    protected void onCreate() {
        Instant now = Instant.now();
        this.createdAt = now;
        this.updatedAt = now;
    }

    @PreUpdate
    protected void onUpdate() {
        this.updatedAt = Instant.now();
    }

    public UUID getId() {
        return id;
    }

    public String getCognitoIssuer() {
        return cognitoIssuer;
    }

    public String getCognitoSubject() {
        return cognitoSubject;
    }

    public String getDisplayName() {
        return displayName;
    }

    public void setDisplayName(String displayName) {
        this.displayName = displayName;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }

    public Instant getDeletionStartedAt() {
        return deletionStartedAt;
    }

    public Instant getDeletedAt() {
        return deletedAt;
    }
}

