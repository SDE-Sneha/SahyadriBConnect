package com.sbc.api;

import java.util.List;

import com.sbc.dto.BusinessResponse;
import com.sbc.persistence.PostgresBusinessReader;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/businesses")
public class BusinessController {

    private final PostgresBusinessReader businesses;

    public BusinessController(PostgresBusinessReader businesses) {
        this.businesses = businesses;
    }

    @GetMapping
    public List<BusinessResponse> getBusinesses(@RequestParam(required = false) String category,
                                                @RequestParam(required = false) String city) {
        return businesses.findPublicBusinesses(category, city).stream().map(BusinessResponse::from).toList();
    }

    @GetMapping("/{id}")
    public BusinessResponse getBusiness(@PathVariable String id) {
        return BusinessResponse.from(businesses.getPublicBusiness(id));
    }
}
