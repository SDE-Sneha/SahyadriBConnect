
package com.sbc.persistence.entity;

import jakarta.persistence.*;

import java.util.UUID;

@Entity
@Table(
        name = "categories",
        uniqueConstraints = {
                @UniqueConstraint(
                        name = "uq_categories_slug",
                        columnNames = "slug"
                )
        }
)
public class CategoryEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(
            name = "parent_id",
            foreignKey = @ForeignKey(name = "fk_categories_parent")
    )
    private CategoryEntity parent;

    @Column(
            name = "slug",
            nullable = false,
            columnDefinition = "text"
    )
    private String slug;

    @Column(
            name = "name",
            nullable = false,
            columnDefinition = "text"
    )
    private String name;

    protected CategoryEntity() {
    }

    public CategoryEntity(String slug, String name) {
        this.slug = slug;
        this.name = name;
    }

    public CategoryEntity(
            String slug,
            String name,
            CategoryEntity parent) {

        this.slug = slug;
        this.name = name;
        this.parent = parent;
    }

    public UUID getId() {
        return id;
    }

    public CategoryEntity getParent() {
        return parent;
    }

    public void setParent(CategoryEntity parent) {
        this.parent = parent;
    }

    public String getSlug() {
        return slug;
    }

    public void setSlug(String slug) {
        this.slug = slug;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }
}
