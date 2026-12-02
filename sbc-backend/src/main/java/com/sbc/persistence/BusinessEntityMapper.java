package com.sbc.persistence;

import java.util.Comparator;

import com.sbc.model.Business;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.BusinessLocationEntity;
import com.sbc.persistence.entity.CategoryEntity;
import org.springframework.stereotype.Component;

@Component
public class BusinessEntityMapper {

    public Business toDomain(BusinessEntity entity) {
        String category = entity.getCategories().stream()
                .min(Comparator.comparing(CategoryEntity::getSlug))
                .map(CategoryEntity::getName)
                .orElse(null);
        BusinessLocationEntity primaryLocation = entity.getLocations().stream()
                .filter(BusinessLocationEntity::isPrimary)
                .findFirst()
                .orElse(null);

        return new Business(
                entity.getId().toString(),
                entity.getName(),
                category,
                entity.getDescription(),
                primaryLocation == null ? null : primaryLocation.getCity(),
                primaryLocation == null ? null : primaryLocation.getRegion(),
                entity.getPhone(),
                entity.getEmail(),
                entity.getWebsite(),
                entity.getStatus());
    }
}
