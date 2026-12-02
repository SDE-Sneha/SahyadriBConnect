package com.sbc.persistence.repository;

import java.util.UUID;

import com.sbc.persistence.entity.BusinessStatusHistoryEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BusinessStatusHistoryJpaRepository extends JpaRepository<BusinessStatusHistoryEntity, UUID> {
}
