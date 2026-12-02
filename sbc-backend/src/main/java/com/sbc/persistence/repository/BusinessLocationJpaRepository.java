package com.sbc.persistence.repository;

import java.util.UUID;

import com.sbc.persistence.entity.BusinessLocationEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BusinessLocationJpaRepository extends JpaRepository<BusinessLocationEntity, UUID> {
}
