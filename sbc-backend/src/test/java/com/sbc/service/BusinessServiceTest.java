package com.sbc.service;

import com.sbc.dto.BusinessRequest;
import com.sbc.dto.BusinessResponse;
import com.sbc.exception.BusinessNotFoundException;
import com.sbc.exception.InvalidBusinessStatusTransitionException;
import com.sbc.model.Business;
import com.sbc.model.BusinessStatus;
import com.sbc.repository.IBusinessRepository;
import com.sbc.repository.InMemoryBusinessRepository;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.EnumSource;
import org.junit.jupiter.params.provider.NullAndEmptySource;
import org.junit.jupiter.params.provider.ValueSource;

import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;


class BusinessServiceTest {

    private IBusinessRepository businessRepository;
    @BeforeEach
    void setUp() {

        businessRepository = mock(IBusinessRepository.class);

        businessService =
                new BusinessService(businessRepository);
    }

    private BusinessService businessService;

    @ParameterizedTest
    @CsvSource({
            "PENDING, APPROVED",
            "PENDING, REJECTED",
            "APPROVED, SUSPENDED",
            "SUSPENDED, APPROVED"
    })
    void shouldSaveValidStatusTransition(BusinessStatus currentStatus, BusinessStatus newStatus) {
        Business business = createBusiness(currentStatus);
        when(businessRepository.findById("B100")).thenReturn(Optional.of(business));
        when(businessRepository.save(business)).thenReturn(business);

        Business result = businessService.updateBusinessStatus("B100", newStatus);

        assertEquals("B100", result.getId());
        assertEquals(newStatus, result.getStatus());
        verify(businessRepository).save(business);
    }

    @ParameterizedTest
    @CsvSource({
            "PENDING, PENDING",
            "PENDING, SUSPENDED",
            "APPROVED, PENDING",
            "APPROVED, APPROVED",
            "APPROVED, REJECTED",
            "REJECTED, PENDING",
            "REJECTED, APPROVED",
            "REJECTED, REJECTED",
            "REJECTED, SUSPENDED",
            "SUSPENDED, PENDING",
            "SUSPENDED, REJECTED",
            "SUSPENDED, SUSPENDED",
            ","
    })
    void shouldRejectInvalidStatusTransition(BusinessStatus currentStatus, BusinessStatus newStatus) {
        assertRejectedTransition(currentStatus, newStatus);
    }

    @ParameterizedTest
    @EnumSource(BusinessStatus.class)
    void shouldRejectNullTargetStatus(BusinessStatus currentStatus) {
        assertRejectedTransition(currentStatus, null);
    }

    @ParameterizedTest
    @EnumSource(BusinessStatus.class)
    void shouldRejectNullCurrentStatus(BusinessStatus newStatus) {
        assertRejectedTransition(null, newStatus);
    }

    private void assertRejectedTransition(BusinessStatus currentStatus, BusinessStatus newStatus) {
        Business business = createBusiness(currentStatus);
        when(businessRepository.findById("B100")).thenReturn(Optional.of(business));

        assertThrows(InvalidBusinessStatusTransitionException.class,
                () -> businessService.updateBusinessStatus("B100", newStatus));

        assertEquals(currentStatus, business.getStatus());
        verify(businessRepository, never()).save(any());
    }

    private Business createBusiness(BusinessStatus status) {

        return new Business(
                "B100",
                "Sahyadri Restaurant",
                "Restaurant",
                "Vegetarian Indian food",
                "Surrey",
                "BC",
                "604-555-2025",
                "hello@sahyadri.example",
                "https://example.com",
                status
        );
    }

    @Test
    void shouldThrowExceptionWhenBusinessNotFound() {

        when(businessRepository.findById("B999"))
                .thenReturn(Optional.empty());

        assertThrows(
                BusinessNotFoundException.class,
                () -> businessService.getBusiness("B999")
        );
    }
    @Test
    void shouldCreateBusinessWithGeneratedIdAndPendingStatus() {

        BusinessRequest request = new BusinessRequest();

        request.setName("Sahyadri Restaurant");
        request.setCategory("Restaurant");
        request.setDescription("Vegetarian Indian food");
        request.setCity("Surrey");
        request.setProvince("BC");
        request.setPhone("604-555-2025");
        request.setEmail("hello@sahyadri.example");
        request.setWebsite("https://example.com");

        when(businessRepository.save(any(Business.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        Business result =
                businessService.createBusiness(request);

        assertEquals(
                "Sahyadri Restaurant",
                result.getName()
        );

        assertEquals(
                "Restaurant",
                result.getCategory()
        );

        assertEquals(
                "Surrey",
                result.getCity()
        );

        assertEquals(
                "BC",
                result.getProvince()
        );

        assertEquals(
                BusinessStatus.PENDING,
                result.getStatus()
        );

        assertEquals(request.getDescription(), result.getDescription());
        assertEquals(request.getPhone(), result.getPhone());
        assertEquals(request.getEmail(), result.getEmail());
        assertEquals(request.getWebsite(), result.getWebsite());

        UUID id = UUID.fromString(result.getId());
        assertEquals(id.toString(), result.getId());
        assertEquals(4, id.version());
        verify(businessRepository).save(result);

        Business second = businessService.createBusiness(request);
        assertNotEquals(result.getId(), second.getId());
        verify(businessRepository).save(second);
    }

    @Test
    void shouldUpdateBusiness() {

        // Existing business
        Business existingBusiness = createBusiness(
                BusinessStatus.APPROVED
        );

        when(businessRepository.findById("B100"))
                .thenReturn(Optional.of(existingBusiness));

        // Updated request
        BusinessRequest request = new BusinessRequest();

        request.setName("Updated Sahyadri Restaurant");
        request.setCategory("Catering");
        request.setDescription("Updated vegetarian Indian food");
        request.setCity("Calgary");
        request.setProvince("AB");
        request.setPhone("604-999-2025");
        request.setEmail("updated@sahyadri.example");
        request.setWebsite("https://example.com/updated");

        // Repository returns the updated business
        when(businessRepository.save(any(Business.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        // Execute
        Business result =
                businessService.updateBusiness(
                        "B100",
                        request
                );

        // Verify updated fields
        assertEquals(
                "B100",
                result.getId()
        );

        assertEquals(
                "Updated Sahyadri Restaurant",
                result.getName()
        );

        assertEquals(
                "Catering",
                result.getCategory()
        );

        assertEquals(
                "Updated vegetarian Indian food",
                result.getDescription()
        );

        assertEquals(
                "Calgary",
                result.getCity()
        );

        assertEquals(
                "AB",
                result.getProvince()
        );

        assertEquals(
                "604-999-2025",
                result.getPhone()
        );

        assertEquals(
                "updated@sahyadri.example",
                result.getEmail()
        );

        assertEquals(
                "https://example.com/updated",
                result.getWebsite()
        );

        // Important business rule:
        // updateBusiness() must preserve the existing status
        assertEquals(
                BusinessStatus.APPROVED,
                result.getStatus()
        );

        // Verify repository save was called
        verify(businessRepository)
                .save(existingBusiness);
    }
    @Test
    void shouldDeleteBusiness() {

        Business business = createBusiness(
                BusinessStatus.APPROVED
        );

        when(businessRepository.findById("B100"))
                .thenReturn(Optional.of(business));

        businessService.deleteBusiness("B100");

        verify(businessRepository)
                .deleteById("B100");
    }
    @Test
    void shouldThrowExceptionWhenDeletingMissingBusiness() {

        when(businessRepository.findById("B999"))
                .thenReturn(Optional.empty());

        assertThrows(
                BusinessNotFoundException.class,
                () -> businessService.deleteBusiness("B999")
        );

        verify(businessRepository, never()).deleteById(any());
    }
    @Test
    void shouldThrowExceptionWhenUpdatingMissingBusinessWithoutSaving() {
        when(businessRepository.findById("B999")).thenReturn(Optional.empty());

        assertThrows(BusinessNotFoundException.class,
                () -> businessService.updateBusiness("B999", new BusinessRequest()));

        verify(businessRepository, never()).save(any());
    }

    @Test
    void shouldThrowExceptionWhenUpdatingMissingBusinessStatusWithoutSaving() {
        when(businessRepository.findById("B999")).thenReturn(Optional.empty());

        assertThrows(BusinessNotFoundException.class,
                () -> businessService.updateBusinessStatus("B999", BusinessStatus.APPROVED));

        verify(businessRepository, never()).save(any());
    }

    @ParameterizedTest
    @NullAndEmptySource
    @ValueSource(strings = {" \t "})
    void shouldIgnoreAbsentSearchFilters(String absentFilter) {
        BusinessService service = new BusinessService(new InMemoryBusinessRepository());

        assertThat(service.searchBusinesses(absentFilter, absentFilter)).extracting(Business::getId)
                .containsExactlyInAnyOrder("B001", "B002", "B003", "B004", "B005");
        assertThat(service.searchBusinesses("fOoD", absentFilter)).extracting(Business::getId)
                .containsExactlyInAnyOrder("B001", "B004");
        assertThat(service.searchBusinesses(absentFilter, "sUrReY")).extracting(Business::getId)
                .containsExactlyInAnyOrder("B001", "B005");
    }

    @Test
    void shouldMatchBothSearchFiltersIgnoringCaseAndExcludeRecordsWithMissingFields() {
        InMemoryBusinessRepository repository = new InMemoryBusinessRepository();
        Business noCategory = createBusiness(BusinessStatus.PENDING);
        noCategory.setCategory(null);
        Business noCity = createBusiness(BusinessStatus.PENDING);
        noCity.setId("B101");
        noCity.setCategory("Food");
        noCity.setCity(null);
        repository.save(noCategory);
        repository.save(noCity);
        BusinessService service = new BusinessService(repository);

        assertThat(service.searchBusinesses("fOoD", "sUrReY")).extracting(Business::getId)
                .containsExactly("B001");
    }

    @ParameterizedTest
    @CsvSource({
            "Retail, Surrey",
            "Food, Victoria",
            "Food, Langley",
            "' Food', Surrey",
            "Food, 'Surrey '"
    })
    void shouldReturnNoMatchesWhenCombinedFiltersDoNotMatch(String category, String city) {
        BusinessService service = new BusinessService(new InMemoryBusinessRepository());

        assertThat(service.searchBusinesses(category, city)).isEmpty();
    }

    @Test
    void shouldGetAllBusinesses() {

        Business business1 = createBusiness(
                BusinessStatus.APPROVED
        );

        Business business2 = new Business(
                "B200",
                "Marathi Academy",
                "Education",
                "Marathi language classes",
                "Langley",
                "BC",
                "604-555-3000",
                "academy@example.com",
                "https://example.com",
                BusinessStatus.PENDING
        );

        when(businessRepository.findAll())
                .thenReturn(java.util.List.of(
                        business1,
                        business2
                ));

        var result =
                businessService.getAllBusinesses();

        assertEquals(
                2,
                result.size()
        );

        assertEquals(
                "B100",
                result.get(0).getId()
        );

        assertEquals(
                "B200",
                result.get(1).getId()
        );

        verify(businessRepository)
                .findAll();
    }
    @Test
    void shouldSearchBusinessesByCategory() {

        Business business = createBusiness(
                BusinessStatus.APPROVED
        );

        when(businessRepository.findByCategory("Restaurant"))
                .thenReturn(java.util.List.of(business));

        var result =
                businessService.searchByCategory("Restaurant");

        assertEquals(
                1,
                result.size()
        );

        assertEquals(
                "Restaurant",
                result.get(0).getCategory()
        );

        assertEquals(
                "B100",
                result.get(0).getId()
        );

        verify(businessRepository)
                .findByCategory("Restaurant");
    }
    @Test
    void shouldSearchBusinessesByCity() {

        Business business = createBusiness(
                BusinessStatus.APPROVED
        );

        when(businessRepository.findByCity("Surrey"))
                .thenReturn(java.util.List.of(business));

        var result =
                businessService.searchByCity("Surrey");

        assertEquals(
                1,
                result.size()
        );

        assertEquals(
                "Surrey",
                result.get(0).getCity()
        );

        assertEquals(
                "B100",
                result.get(0).getId()
        );

        verify(businessRepository)
                .findByCity("Surrey");
    }
    @Test
    void shouldConvertBusinessToBusinessResponse() {

        Business business = createBusiness(
                BusinessStatus.APPROVED
        );

        BusinessResponse response =
                businessService.toResponse(business);

        assertNotNull(response);

        assertEquals(
                "B100",
                response.getId()
        );

        assertEquals(
                "Sahyadri Restaurant",
                response.getName()
        );

        assertEquals(
                "Restaurant",
                response.getCategory()
        );

        assertEquals(
                "Vegetarian Indian food",
                response.getDescription()
        );

        assertEquals(
                "Surrey",
                response.getCity()
        );

        assertEquals(
                "BC",
                response.getProvince()
        );

        assertEquals(
                "604-555-2025",
                response.getPhone()
        );

        assertEquals(
                "hello@sahyadri.example",
                response.getEmail()
        );

        assertEquals(
                "https://example.com",
                response.getWebsite()
        );

        assertEquals(
                BusinessStatus.APPROVED,
                response.getStatus()
        );
    }
}