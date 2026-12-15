package com.sbc.api;

import com.sbc.dto.BusinessRequest;
import com.sbc.dto.BusinessResponse;
import com.sbc.model.Business;
import com.sbc.model.BusinessStatus;
import com.sbc.service.BusinessService;


import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.util.List;


public class LegacyBusinessController {

    private static final Logger log = LoggerFactory.getLogger(LegacyBusinessController.class);

    private final BusinessService businessService;

    public LegacyBusinessController(BusinessService businessService) {
        this.businessService = businessService;
    }

    // GET - All / Search

    public List<BusinessResponse> getBusinesses(
            String category,
            String city) {

        log.info("Fetching businesses with category={} and city={}", category, city);

        List<Business> businesses;

        if (category != null) {
            businesses = businessService.searchByCategory(category);

        } else if (city != null) {
            businesses = businessService.searchByCity(city);

        } else {
            businesses = businessService.getAllBusinesses();
        }

        List<BusinessResponse> response = businesses.stream()
                .map(businessService::toResponse)
                .toList();

        log.debug("Found {} businesses for filters category={} city={}", response.size(), category, city);
        return response;
    }

    // GET - One Business

    public BusinessResponse getBusiness(
            String id) {

        log.info("Fetching business by id={}", id);
        Business business = businessService.getBusiness(id);
        BusinessResponse response = businessService.toResponse(business);
        log.debug("Business retrieved id={}", id);
        return response;
    }

    // POST - Create

    public BusinessResponse createBusiness(
            BusinessRequest request) {

        log.info("Creating business with name={} city={} category={}", request.getName(), request.getCity(), request.getCategory());
        Business business = businessService.createBusiness(request);
        BusinessResponse response = businessService.toResponse(business);
        log.info("Business created successfully id={} status={}", response.getId(), response.getStatus());
        return response;
    }

    // PUT - Update

    public BusinessResponse updateBusiness(
            String id,
            BusinessRequest request) {

        log.info("Updating business id={} with name={} city={} category={}", id, request.getName(), request.getCity(), request.getCategory());
        Business business = businessService.updateBusiness(id, request);
        BusinessResponse response = businessService.toResponse(business);
        log.info("Business updated successfully id={} status={}", response.getId(), response.getStatus());
        return response;
    }

    // DELETE


    public void deleteBusiness(
            String id) {

        log.warn("Deleting business id={}", id);
        businessService.deleteBusiness(id);
        log.info("Business deleted successfully id={}", id);
    }

    // ADMIN - Approve

    public BusinessResponse approveBusiness(
            String id) {

        log.info("Approving business id={}", id);
        Business business = businessService.updateBusinessStatus(id, BusinessStatus.APPROVED);
        BusinessResponse response = businessService.toResponse(business);
        log.info("Business approved id={} status={}", response.getId(), response.getStatus());
        return response;
    }

    // ADMIN - Reject

    public BusinessResponse rejectBusiness(
            String id) {

        log.info("Rejecting business id={}", id);
        Business business = businessService.updateBusinessStatus(id, BusinessStatus.REJECTED);
        BusinessResponse response = businessService.toResponse(business);
        log.info("Business rejected id={} status={}", response.getId(), response.getStatus());
        return response;
    }

    // ADMIN - Suspend

    public BusinessResponse suspendBusiness(
            String id) {

        log.info("Suspending business id={}", id);
        Business business = businessService.updateBusinessStatus(id, BusinessStatus.SUSPENDED);
        BusinessResponse response = businessService.toResponse(business);
        log.info("Business suspended id={} status={}", response.getId(), response.getStatus());
        return response;
    }
}