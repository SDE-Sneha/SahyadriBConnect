
package com.sbc.persistence.entity;

import jakarta.persistence.*;

import java.time.Instant;
import java.util.Objects;
import java.util.UUID;

@Entity
@Table(
        name = "account_deletion_requests",
        uniqueConstraints = @UniqueConstraint(
                name = "uq_account_deletion_requests_user",
                columnNames = "user_id"
        )
)
public class AccountDeletionRequestEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "user_id",
            nullable = false,
            updatable = false,
            foreignKey = @ForeignKey(
                    name = "fk_account_deletion_requests_user"
            )
    )
    private UserEntity user;

    @Column(
            name = "requested_at",
            nullable = false,
            updatable = false
    )
    private Instant requestedAt;

    @Column(name = "next_attempt_at", nullable = false)
    private Instant nextAttemptAt;

    @Column(name = "attempt_count", nullable = false)
    private int attemptCount;

    @Column(name = "lease_token")
    private UUID leaseToken;

    @Column(name = "lease_expires_at")
    private Instant leaseExpiresAt;

    @Column(
            name = "last_error_code",
            columnDefinition = "text"
    )
    private String lastErrorCode;

    @Column(name = "completed_at")
    private Instant completedAt;

    protected AccountDeletionRequestEntity() {
    }

    public AccountDeletionRequestEntity(UserEntity user) {
        this.user = Objects.requireNonNull(user);
        this.attemptCount = 0;
    }

    @PrePersist
    protected void onCreate() {

        Instant now = Instant.now();

        if (requestedAt == null) {
            requestedAt = now;
        }

        if (nextAttemptAt == null) {
            nextAttemptAt = requestedAt;
        }
    }

    public UUID getId() {
        return id;
    }

    public UserEntity getUser() {
        return user;
    }

    public Instant getRequestedAt() {
        return requestedAt;
    }

    public Instant getNextAttemptAt() {
        return nextAttemptAt;
    }

    public int getAttemptCount() {
        return attemptCount;
    }

    public UUID getLeaseToken() {
        return leaseToken;
    }

    public Instant getLeaseExpiresAt() {
        return leaseExpiresAt;
    }

    public String getLastErrorCode() {
        return lastErrorCode;
    }

    public Instant getCompletedAt() {
        return completedAt;
    }

    public boolean isCompleted() {
        return completedAt != null;
    }

    public boolean hasActiveLease(Instant now) {
        Objects.requireNonNull(now);

        return leaseToken != null
                && leaseExpiresAt != null
                && leaseExpiresAt.isAfter(now);
    }
}
