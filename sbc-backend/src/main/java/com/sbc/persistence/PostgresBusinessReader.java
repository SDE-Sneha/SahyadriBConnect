package com.sbc.persistence;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import com.sbc.exception.BusinessNotFoundException;
import com.sbc.model.Business;
import com.sbc.persistence.repository.BusinessJpaRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class PostgresBusinessReader {

    private final BusinessJpaRepository repository;
    private final BusinessEntityMapper mapper;

    public PostgresBusinessReader(BusinessJpaRepository repository, BusinessEntityMapper mapper) {
        this.repository = repository;
        this.mapper = mapper;
    }

    public Business getPublicBusiness(String id) {
        UUID uuid;
        try {
            uuid = UUID.fromString(id);
        } catch (IllegalArgumentException invalid) {
            throw new BusinessNotFoundException(id);
        }
        if (!uuid.toString().equalsIgnoreCase(id)) {
            throw new BusinessNotFoundException(id);
        }
        return findPublicById(uuid).orElseThrow(() -> new BusinessNotFoundException(id));
    }

    public Optional<Business> findPublicById(UUID id) {
        return repository.findPublicById(id).map(mapper::toDomain);
    }

    public List<Business> findPublicBusinesses(String category, String city) {
        return repository.findPublicBusinesses(category, city).stream()
                .map(mapper::toDomain)
                .toList();
    }
}
