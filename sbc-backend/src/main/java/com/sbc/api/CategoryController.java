package com.sbc.api;

import java.util.List;

import com.sbc.service.CategoryService;
import com.sbc.service.CategoryService.Category;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/categories")
public class CategoryController {

    private final CategoryService categories;

    public CategoryController(CategoryService categories) {
        this.categories = categories;
    }

    @GetMapping
    public List<Category> getCategories() {
        return categories.getCategories();
    }
}
