
package com.sbc.persistence.entity;

import jakarta.persistence.*;

import java.util.Objects;
import java.util.UUID;

@Entity
@Table(name = "business_locations")
public class BusinessLocationEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "business_id",
            nullable = false,
            foreignKey = @ForeignKey(
                    name = "fk_business_locations_business"
            )
    )
    private BusinessEntity business;

    @Column(
            name = "country_code",
            nullable = false,
            length = 2
    )
    private String countryCode;

    @Column(name = "region", columnDefinition = "text")
    private String region;

    @Column(
            name = "city",
            nullable = false,
            columnDefinition = "text"
    )
    private String city;

    @Column(name = "postal_code", columnDefinition = "text")
    private String postalCode;

    @Column(name = "address_line_1", columnDefinition = "text")
    private String addressLine1;

    @Column(name = "address_line_2", columnDefinition = "text")
    private String addressLine2;

    @Column(name = "is_primary", nullable = false)
    private boolean primary;

    protected BusinessLocationEntity() {
    }

    public BusinessLocationEntity(
            BusinessEntity business,
            String countryCode,
            String region,
            String city,
            boolean primary) {

        this.business = Objects.requireNonNull(business);
        this.countryCode = Objects.requireNonNull(countryCode);
        this.region = region;
        this.city = Objects.requireNonNull(city);
        this.primary = primary;
    }

    public UUID getId() {
        return id;
    }

    public BusinessEntity getBusiness() {
        return business;
    }

    public String getCountryCode() {
        return countryCode;
    }

    public void setCountryCode(String countryCode) {
        this.countryCode = Objects.requireNonNull(countryCode);
    }

    public String getRegion() {
        return region;
    }

    public void setRegion(String region) {
        this.region = region;
    }

    public String getCity() {
        return city;
    }

    public void setCity(String city) {
        this.city = Objects.requireNonNull(city);
    }

    public String getPostalCode() {
        return postalCode;
    }

    public void setPostalCode(String postalCode) {
        this.postalCode = postalCode;
    }

    public String getAddressLine1() {
        return addressLine1;
    }

    public void setAddressLine1(String addressLine1) {
        this.addressLine1 = addressLine1;
    }

    public String getAddressLine2() {
        return addressLine2;
    }

    public void setAddressLine2(String addressLine2) {
        this.addressLine2 = addressLine2;
    }

    public boolean isPrimary() {
        return primary;
    }

    public void setPrimary(boolean primary) {
        this.primary = primary;
    }
}
