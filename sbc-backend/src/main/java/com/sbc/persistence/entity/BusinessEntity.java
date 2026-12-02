
package com.sbc.persistence.entity;

import com.sbc.model.BusinessStatus;
import jakarta.persistence.*;

import java.time.Instant;
import java.util.HashSet;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
@Entity
@Table(name = "businesses")
public class BusinessEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "owner_id",
            nullable = false,
            foreignKey = @ForeignKey(name = "fk_businesses_owner")
    )
    private UserEntity owner;

    @Column(name = "name", nullable = false, columnDefinition = "text")
    private String name;

    @Column(name = "description", columnDefinition = "text")
    private String description;

    @Column(name = "phone", columnDefinition = "text")
    private String phone;

    @Column(name = "email", columnDefinition = "text")
    private String email;

    @Column(name = "website", columnDefinition = "text")
    private String website;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, columnDefinition = "text")
    private BusinessStatus status = BusinessStatus.PENDING;

    @Column(name = "publication_consented_at", nullable = false)
    private Instant publicationConsentedAt;

    @Column(
            name = "publication_policy_version",
            nullable = false,
            columnDefinition = "text"
    )
    private String publicationPolicyVersion;

    @Column(name = "status_changed_at", nullable = false)
    private Instant statusChangedAt;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Column(name = "deleted_at")
    private Instant deletedAt;

    @Version
    @Column(name = "version", nullable = false)
    private Long version;

    @ManyToMany(fetch = FetchType.LAZY)
    @JoinTable(
            name = "business_categories",
            joinColumns = @JoinColumn(
                    name = "business_id",
                    foreignKey = @ForeignKey(
                            name = "fk_business_categories_business"
                    )
            ),
            inverseJoinColumns = @JoinColumn(
                    name = "category_id",
                    foreignKey = @ForeignKey(
                            name = "fk_business_categories_category"
                    )
            )
    )
    private Set<CategoryEntity> categories = new HashSet<>();
    @OneToMany(
            mappedBy = "business",
            fetch = FetchType.LAZY
    )
    private List<BusinessLocationEntity> locations =
            new ArrayList<>();

    protected BusinessEntity() {
    }

    public BusinessEntity(
            UserEntity owner,
            String name,
            Instant publicationConsentedAt,
            String publicationPolicyVersion) {

        this.owner = Objects.requireNonNull(owner);
        this.name = Objects.requireNonNull(name);
        this.publicationConsentedAt =
                Objects.requireNonNull(publicationConsentedAt);
        this.publicationPolicyVersion =
                Objects.requireNonNull(publicationPolicyVersion);
    }

    @PrePersist
    protected void onCreate() {
        Instant now = Instant.now();
        this.createdAt = now;
        this.updatedAt = now;
        this.statusChangedAt = now;
    }

    @PreUpdate
    protected void onUpdate() {
        this.updatedAt = Instant.now();
    }

    public void markAggregateUpdated() {
        Instant now = Instant.now();
        updatedAt = now.isAfter(updatedAt) ? now : updatedAt.plusNanos(1);
    }

    public UUID getId() {
        return id;
    }

    public UserEntity getOwner() {
        return owner;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public String getPhone() {
        return phone;
    }

    public void setPhone(String phone) {
        this.phone = phone;
    }

    public String getEmail() {
        return email;
    }

    public void setEmail(String email) {
        this.email = email;
    }

    public String getWebsite() {
        return website;
    }

    public void setWebsite(String website) {
        this.website = website;
    }

    public BusinessStatus getStatus() {
        return status;
    }

    public void changeStatus(BusinessStatus newStatus) {
        Objects.requireNonNull(newStatus);

        if (this.status != newStatus) {
            this.status = newStatus;
            this.statusChangedAt = Instant.now();
        }
    }

    public void refreshPublicationConsent(Instant consentedAt, String policyVersion) {
        publicationConsentedAt = Objects.requireNonNull(consentedAt);
        publicationPolicyVersion = Objects.requireNonNull(policyVersion);
    }

    public Instant getPublicationConsentedAt() {
        return publicationConsentedAt;
    }

    public String getPublicationPolicyVersion() {
        return publicationPolicyVersion;
    }

    public Instant getStatusChangedAt() {
        return statusChangedAt;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }

    public Instant getDeletedAt() {
        return deletedAt;
    }

    public Long getVersion() {
        return version;
    }

    public Set<CategoryEntity> getCategories() {
        return Collections.unmodifiableSet(categories);
    }

    public void addCategory(CategoryEntity category) {
        categories.add(Objects.requireNonNull(category));
    }

    public void removeCategory(CategoryEntity category) {
        categories.remove(category);
    }

    public boolean isDeleted() {
        return deletedAt != null;
    }

    public void markDeleted() {
        if (deletedAt == null) {
            deletedAt = Instant.now();
        }
    }

    public List<BusinessLocationEntity> getLocations() {
        return Collections.unmodifiableList(locations);
    }

    public BusinessLocationEntity addLocation(
            String countryCode,
            String region,
            String city,
            boolean primary) {

        BusinessLocationEntity location =
                new BusinessLocationEntity(
                        this,
                        countryCode,
                        region,
                        city,
                        primary
                );

        locations.add(location);

        return location;
    }
}
