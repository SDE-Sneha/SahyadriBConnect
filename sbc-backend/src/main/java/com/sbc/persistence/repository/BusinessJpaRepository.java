package com.sbc.persistence.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import com.sbc.persistence.entity.BusinessEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface BusinessJpaRepository extends JpaRepository<BusinessEntity, UUID> {

    @Query("""
            select b from BusinessEntity b
            where b.id = :id and b.status = com.sbc.model.BusinessStatus.APPROVED
                and b.deletedAt is null
            """)
    Optional<BusinessEntity> findPublicById(@Param("id") UUID id);

    @Query("""
            select b from BusinessEntity b
            where b.status = com.sbc.model.BusinessStatus.APPROVED and b.deletedAt is null
                and (cast(:category as String) is null or exists (
                    select c.id from BusinessEntity categorized join categorized.categories c
                    where categorized.id = b.id and lower(c.name) = lower(cast(:category as String))
                ))
                and (cast(:city as String) is null or exists (
                    select l.id from BusinessLocationEntity l
                    where l.business = b and l.primary = true and lower(l.city) = lower(cast(:city as String))
                ))
            order by lower(b.name), b.id
            """)
    List<BusinessEntity> findPublicBusinesses(@Param("category") String category, @Param("city") String city);

    @Query("""
            select b from BusinessEntity b
            where b.status = com.sbc.model.BusinessStatus.PENDING and b.deletedAt is null
            order by b.statusChangedAt, b.id
            """)
    List<BusinessEntity> findPendingForModeration();

    Optional<BusinessEntity> findByIdAndDeletedAtIsNull(UUID id);

    List<BusinessEntity> findByOwner_IdAndDeletedAtIsNullOrderByUpdatedAtDescIdDesc(UUID ownerId);

    Optional<BusinessEntity> findByIdAndOwner_IdAndDeletedAtIsNull(UUID id, UUID ownerId);
}
