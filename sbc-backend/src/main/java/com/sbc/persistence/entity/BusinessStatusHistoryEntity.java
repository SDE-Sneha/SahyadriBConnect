
package com.sbc.persistence.entity;

import com.sbc.model.BusinessStatus;
import jakarta.persistence.*;

import java.time.Instant;
import java.util.Objects;
import java.util.UUID;

@Entity
@Table(
        name = "business_status_history",
        uniqueConstraints = {
                @UniqueConstraint(
                        columnNames = {
                                "business_id",
                                "business_version"
                        }
                )
        }
)
public class BusinessStatusHistoryEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "business_id",
            nullable = false,
            updatable = false
    )
    private BusinessEntity business;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "actor_user_id",
            nullable = false,
            updatable = false
    )
    private UserEntity actor;

    @Enumerated(EnumType.STRING)
    @Column(
            name = "from_status",
            columnDefinition = "text",
            updatable = false
    )
    private BusinessStatus fromStatus;

    @Enumerated(EnumType.STRING)
    @Column(
            name = "to_status",
            nullable = false,
            columnDefinition = "text",
            updatable = false
    )
    private BusinessStatus toStatus;

    @Column(
            name = "business_version",
            nullable = false,
            updatable = false
    )
    private long businessVersion;

    @Column(
            name = "occurred_at",
            nullable = false,
            updatable = false
    )
    private Instant occurredAt;

    @Column(
            name = "reason",
            columnDefinition = "text",
            updatable = false
    )
    private String reason;

    protected BusinessStatusHistoryEntity() {
    }

    public BusinessStatusHistoryEntity(
            BusinessEntity business,
            UserEntity actor,
            BusinessStatus fromStatus,
            BusinessStatus toStatus,
            long businessVersion,
            String reason) {

        this.business = Objects.requireNonNull(business);
        this.actor = Objects.requireNonNull(actor);
        this.fromStatus = fromStatus;
        this.toStatus = Objects.requireNonNull(toStatus);
        this.businessVersion = businessVersion;
        this.reason = reason;

        validateTransition();
    }

    private void validateTransition() {

        if (fromStatus == null) {
            if (toStatus != BusinessStatus.PENDING
                    || businessVersion != 0) {
                throw new IllegalArgumentException(
                        "Initial status must be PENDING at version 0"
                );
            }
        } else {
            if (fromStatus == toStatus
                    || businessVersion <= 0) {
                throw new IllegalArgumentException(
                        "Invalid status history transition"
                );
            }
        }

        if ((toStatus == BusinessStatus.REJECTED
                || toStatus == BusinessStatus.SUSPENDED)
                && (reason == null || reason.isBlank())) {

            throw new IllegalArgumentException(
                    "Reason is required for rejection or suspension"
            );
        }
    }

    @PrePersist
    protected void onCreate() {
        this.occurredAt = Instant.now();
    }

    public UUID getId() {
        return id;
    }

    public BusinessEntity getBusiness() {
        return business;
    }

    public UserEntity getActor() {
        return actor;
    }

    public BusinessStatus getFromStatus() {
        return fromStatus;
    }

    public BusinessStatus getToStatus() {
        return toStatus;
    }

    public long getBusinessVersion() {
        return businessVersion;
    }

    public Instant getOccurredAt() {
        return occurredAt;
    }

    public String getReason() {
        return reason;
    }
}
