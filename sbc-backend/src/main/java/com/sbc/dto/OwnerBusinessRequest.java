package com.sbc.dto;

import java.util.UUID;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;

public record OwnerBusinessRequest(
        @NotBlank String name,
        @NotNull UUID categoryId,
        String description,
        @NotBlank String city,
        @NotBlank String region,
        @NotBlank @Pattern(regexp = "CA") String countryCode,
        @Pattern(regexp = "(?:\\+1[ .-]?)?(?:\\([0-9]{3}\\)[ .-]?|[0-9]{3}[ .-]?)[0-9]{3}[ .-]?[0-9]{4}") String phone,
        @Email String email,
        String website) {

    public record Create(@NotNull @Valid OwnerBusinessRequest listing,
                         boolean publicationConsent, @NotBlank String publicationPolicyVersion) {}

    public record Update(@NotNull @Valid OwnerBusinessRequest listing,
                         @NotNull @PositiveOrZero Long expectedVersion,
                         boolean publicationConsent, String publicationPolicyVersion) {}
}
