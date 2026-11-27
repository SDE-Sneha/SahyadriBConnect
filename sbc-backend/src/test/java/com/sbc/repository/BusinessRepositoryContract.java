package com.sbc.repository;

import com.sbc.model.Business;
import com.sbc.model.BusinessStatus;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Extend this suite with a repository backed by an isolated, empty store for each test.
 */
abstract class BusinessRepositoryContract {

    private IBusinessRepository repository;

    protected abstract IBusinessRepository createEmptyRepository();

    @BeforeEach
    void setUpContract() {
        repository = createEmptyRepository();
    }

    @Test
    void findsBusinessByExactId() {
        Business business = business("Contract-1", "First Business", "Food", "Surrey");
        repository.save(business);

        assertThat(repository.findById("Contract-1")).hasValueSatisfying(found ->
                assertThat(found).usingRecursiveComparison().isEqualTo(business));
    }

    @ParameterizedTest
    @ValueSource(strings = {"missing", "", "contract-1"})
    void returnsEmptyForUnknownIds(String id) {
        repository.save(business("Contract-1", "First Business", "Food", "Surrey"));

        assertThat(repository.findById(id)).isEmpty();
    }

    @Test
    void findsNoBusinessesInAnEmptyRepository() {
        assertThat(repository.findAll()).isEmpty();
    }

    @Test
    void findAllReturnsAnIndependentListOfRecords() {
        saveSearchFixtures();
        List<Business> earlierResults = repository.findAll();

        repository.deleteById("Contract-2");
        repository.save(business("Contract-4", "Fourth Business", "Education", "Burnaby"));

        assertIds(earlierResults, "Contract-1", "Contract-2", "Contract-3");
        assertIds(repository.findAll(), "Contract-1", "Contract-3", "Contract-4");
    }

    @ParameterizedTest
    @ValueSource(strings = {"Food", "fOoD"})
    void findsWholeCategoryRegardlessOfCase(String category) {
        saveSearchFixtures();

        assertIds(repository.findByCategory(category), "Contract-1", "Contract-2");
    }

    @ParameterizedTest
    @ValueSource(strings = {"Foo", " Food", "Food ", " ", "", "Retail"})
    void doesNotMatchPartialOrPaddedCategories(String category) {
        saveSearchFixtures();

        assertThat(repository.findByCategory(category)).isEmpty();
    }

    @ParameterizedTest
    @ValueSource(strings = {"Surrey", "sUrReY"})
    void findsWholeCityRegardlessOfCase(String city) {
        saveSearchFixtures();

        assertIds(repository.findByCity(city), "Contract-1", "Contract-3");
    }

    @ParameterizedTest
    @ValueSource(strings = {"Surr", " Surrey", "Surrey ", " ", "", "Burnaby"})
    void doesNotMatchPartialOrPaddedCities(String city) {
        saveSearchFixtures();

        assertThat(repository.findByCity(city)).isEmpty();
    }

    @Test
    void savesNewRecordsAndReturnsTheirValues() {
        Business first = business("Contract-1", "First Business", "Food", "Surrey");
        Business second = business("Contract-2", "Second Business", "Education", "Langley");

        assertThat(repository.save(first)).usingRecursiveComparison().isEqualTo(first);
        assertIds(repository.findAll(), "Contract-1");

        assertThat(repository.save(second)).usingRecursiveComparison().isEqualTo(second);
        assertIds(repository.findAll(), "Contract-1", "Contract-2");
    }

    @Test
    void savingADuplicateIdReplacesTheRecordWithoutIncreasingTheCount() {
        saveSearchFixtures();
        Business replacement = business("Contract-1", "Updated Business", "Education", "Burnaby");
        replacement.setStatus(BusinessStatus.APPROVED);

        assertThat(repository.save(replacement)).usingRecursiveComparison().isEqualTo(replacement);
        assertThat(repository.findById("Contract-1")).hasValueSatisfying(found ->
                assertThat(found).usingRecursiveComparison().isEqualTo(replacement));
        assertIds(repository.findAll(), "Contract-1", "Contract-2", "Contract-3");
        assertIds(repository.findByCategory("Food"), "Contract-2");
        assertIds(repository.findByCity("Burnaby"), "Contract-1");
    }

    @Test
    void deletesAnExistingIdAndAllowsRepeatedDeletion() {
        saveSearchFixtures();

        repository.deleteById("Contract-2");
        assertThat(repository.findById("Contract-2")).isEmpty();
        assertIds(repository.findAll(), "Contract-1", "Contract-3");

        repository.deleteById("Contract-2");
        assertIds(repository.findAll(), "Contract-1", "Contract-3");
    }

    @Test
    void deletingANonexistentIdLeavesOtherRecordsIntact() {
        saveSearchFixtures();

        repository.deleteById("missing");

        assertIds(repository.findAll(), "Contract-1", "Contract-2", "Contract-3");
    }

    private void saveSearchFixtures() {
        repository.save(business("Contract-1", "First Business", "Food", "Surrey"));
        repository.save(business("Contract-2", "Second Business", "Food", "Langley"));
        repository.save(business("Contract-3", "Third Business", "Education", "Surrey"));
    }

    static Business business(String id, String name, String category, String city) {
        return new Business(id, name, category, "Business description", city, "BC",
                "604-555-9999", "test@example.com", "https://example.com", BusinessStatus.PENDING);
    }

    static void assertIds(List<Business> businesses, String... ids) {
        assertThat(businesses).extracting(Business::getId).containsExactlyInAnyOrder(ids);
    }
}
