package com.sbc.persistence.repository;

import java.util.UUID;

import com.sbc.persistence.entity.UserEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserJpaRepository extends JpaRepository<UserEntity, UUID> {
}
