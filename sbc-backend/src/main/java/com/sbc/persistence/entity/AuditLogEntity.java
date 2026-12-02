
package com.sbc.persistence.entity;

import jakarta.persistence.*;

import java.time.Instant;
import java.util.Objects;
import java.util.UUID;

@Entity
@Table(name = "audit_logs")
public class AuditLogEntity {

    public enum TargetType {
        USER,
        BUSINESS,
        CATEGORY,
        ACCOUNT_DELETION_REQUEST
    }

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(
            name = "actor_user_id",
            updatable = false,
            foreignKey = @ForeignKey(
                    name = "fk_audit_logs_actor"
            )
    )
    private UserEntity actor;

    @Column(
            name = "action",
            nullable = false,
            columnDefinition = "text",
            updatable = false
    )
    private String action;

    @Enumerated(EnumType.STRING)
    @Column(
            name = "target_type",
            nullable = false,
            columnDefinition = "text",
            updatable = false
    )
    private TargetType targetType;

    @Column(
            name = "target_id",
            nullable = false,
            updatable = false
    )
    private UUID targetId;

    @Column(
            name = "outcome",
            nullable = false,
            columnDefinition = "text",
            updatable = false
    )
    private String outcome = "SUCCESS";

    @Column(
            name = "occurred_at",
            nullable = false,
            updatable = false
    )
    private Instant occurredAt;

    @Column(
            name = "reason_code",
            columnDefinition = "text",
            updatable = false
    )
    private String reasonCode;

    protected AuditLogEntity() {
    }

    public AuditLogEntity(
            UserEntity actor,
            String action,
            TargetType targetType,
            UUID targetId,
            String reasonCode) {

        if (action == null || action.isBlank()) {
            throw new IllegalArgumentException(
                    "Audit action is required"
            );
        }

        if (reasonCode != null && reasonCode.isBlank()) {
            throw new IllegalArgumentException(
                    "Reason code cannot be blank"
            );
        }

        this.actor = actor;
        this.action = action;
        this.targetType = Objects.requireNonNull(targetType);
        this.targetId = Objects.requireNonNull(targetId);
        this.reasonCode = reasonCode;
    }

    @PrePersist
    protected void onCreate() {
        this.occurredAt = Instant.now();
    }

    public UUID getId() {
        return id;
    }

    public UserEntity getActor() {
        return actor;
    }

    public String getAction() {
        return action;
    }

    public TargetType getTargetType() {
        return targetType;
    }

    public UUID getTargetId() {
        return targetId;
    }

    public String getOutcome() {
        return outcome;
    }

    public Instant getOccurredAt() {
        return occurredAt;
    }

    public String getReasonCode() {
        return reasonCode;
    }
}
