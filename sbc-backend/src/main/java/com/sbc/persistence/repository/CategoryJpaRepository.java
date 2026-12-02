package com.sbc.persistence.repository;

import java.util.Optional;
import java.util.UUID;

import com.sbc.persistence.entity.CategoryEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CategoryJpaRepository extends JpaRepository<CategoryEntity, UUID> {

    Optional<CategoryEntity> findBySlug(String slug);
}
