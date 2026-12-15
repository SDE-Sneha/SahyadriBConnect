package com.sbc.service;

import java.util.List;
import java.util.UUID;

import com.sbc.persistence.repository.CategoryJpaRepository;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class CategoryService {

    public record Category(UUID id, String name, String slug) {}

    private final CategoryJpaRepository categories;

    public CategoryService(CategoryJpaRepository categories) {
        this.categories = categories;
    }

    @Transactional(readOnly = true)
    public List<Category> getCategories() {
        return categories.findAll(Sort.by("name", "slug")).stream()
                .map(category -> new Category(category.getId(), category.getName(), category.getSlug()))
                .toList();
    }
}
