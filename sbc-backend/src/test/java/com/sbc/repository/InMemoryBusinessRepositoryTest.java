package com.sbc.repository;

import com.sbc.model.Business;
import com.sbc.model.BusinessStatus;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;

import static com.sbc.repository.BusinessRepositoryContract.assertIds;
import static com.sbc.repository.BusinessRepositoryContract.business;
import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class InMemoryBusinessRepositoryTest {

    private InMemoryBusinessRepository repository;

    @BeforeEach
    void setUp() {
        repository = new InMemoryBusinessRepository();
    }

    @Test
    void initializesAllFiveSampleBusinesses() {
        assertSampleData();
    }

    @Test
    void findAllReturnsAMutableListIndependentOfTheRepository() {
        List<Business> results = repository.findAll();

        results.clear();

        assertThat(results).isEmpty();
        assertIds(repository.findAll(), "B001", "B002", "B003", "B004", "B005");
    }

    @Test
    void nullSearchTermsMatchNothingWithSampleData() {
        assertThat(repository.findByCategory(null)).isEmpty();
        assertThat(repository.findByCity(null)).isEmpty();
    }

    @Test
    void rejectsNullIdForLookupAndDeletion() {
        assertThrows(NullPointerException.class, () -> repository.findById(null));
        assertThrows(NullPointerException.class, () -> repository.deleteById(null));
        assertSampleData();
    }

    @Test
    void rejectsNullBusinessAndNullBusinessIdWithoutChangingRecords() {
        assertThrows(NullPointerException.class, () -> repository.save(null));
        Business noId = business(null, "No ID", "Food", "Surrey");
        assertThrows(NullPointerException.class, () -> repository.save(noId));
        assertSampleData();
    }

    @Test
    void acceptsAnEmptyId() {
        Business emptyId = business("", "Empty ID", "Food", "Surrey");
        repository.save(emptyId);

        assertThat(repository.findById("")).containsSame(emptyId);
        assertIds(repository.findAll(), "B001", "B002", "B003", "B004", "B005", "");
    }

    @Test
    void nullStoredCategoryMakesCategorySearchThrow() {
        repository.save(business("B100", "No Category", null, "Surrey"));

        assertThrows(NullPointerException.class, () -> repository.findByCategory("Food"));
    }

    @Test
    void nullStoredCityMakesCitySearchThrow() {
        repository.save(business("B100", "No City", "Food", null));

        assertThrows(NullPointerException.class, () -> repository.findByCity("Surrey"));
    }

    @Test
    void savesAndReturnsTheSameMutableObjectThroughEveryReadMethod() {
        Business saved = business("B100", "Original", "Retail", "Victoria");
        assertThat(repository.save(saved)).isSameAs(saved);
        Business found = repository.findById("B100").orElseThrow();

        assertThat(found).isSameAs(saved);
        assertThat(repository.findAll()).anySatisfy(record -> assertThat(record).isSameAs(saved));
        assertThat(repository.findByCategory("Retail")).singleElement().isSameAs(saved);
        assertThat(repository.findByCity("Victoria")).singleElement().isSameAs(saved);

        saved.setName("Changed through save argument");
        found.setCity("Burnaby");

        assertThat(repository.findById("B100").orElseThrow().getName())
                .isEqualTo("Changed through save argument");
        assertThat(repository.findByCity("Victoria")).isEmpty();
        assertIds(repository.findByCity("Burnaby"), "B004", "B100");
    }

    @Test
    void mutatingTheStoredIdLeavesTheOldKeyInPlace() {
        Business saved = business("B100", "Original", "Food", "Surrey");
        repository.save(saved);

        saved.setId("B101");

        assertThat(repository.findById("B100")).hasValueSatisfying(found ->
                assertThat(found.getId()).isEqualTo("B101"));
        assertThat(repository.findById("B101")).isEmpty();
        repository.deleteById("B101");
        assertThat(repository.findById("B100")).containsSame(saved);
    }

    @Test
    void resetRestoresSamplesAndDiscardsAddedAndModifiedRecords() {
        Business original = repository.findById("B001").orElseThrow();
        original.setName("Changed");
        repository.deleteById("B002");
        repository.save(business("B100", "Added", "Retail", "Victoria"));

        repository.reset();

        assertSampleData();
        assertThat(repository.findById("B100")).isEmpty();
        assertThat(repository.findById("B001").orElseThrow()).isNotSameAs(original);
    }

    @Test
    void freshInstancesDoNotShareWritesOrMutatedSampleObjects() {
        repository.save(business("B100", "Added", "Retail", "Victoria"));
        repository.deleteById("B002");
        repository.findById("B001").orElseThrow().setStatus(BusinessStatus.SUSPENDED);

        InMemoryBusinessRepository fresh = new InMemoryBusinessRepository();

        assertThat(fresh.findAll()).usingRecursiveFieldByFieldElementComparator()
                .containsExactlyInAnyOrderElementsOf(sampleBusinesses());
        assertThat(fresh.findById("B100")).isEmpty();
        assertThat(repository.findById("B100")).isPresent();
        assertThat(repository.findById("B002")).isEmpty();
    }

    @Test
    void concurrentSaveAndDeleteOnDistinctIdsBothTakeEffect() throws Exception {
        Business added = business("B100", "Added", "Retail", "Victoria");
        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        ExecutorService workers = Executors.newFixedThreadPool(2);
        try {
            Future<Business> save = workers.submit(() -> {
                awaitStart(ready, start);
                return repository.save(added);
            });
            Future<?> delete = workers.submit(() -> {
                awaitStart(ready, start);
                repository.deleteById("B002");
                return null;
            });
            assertTrue(ready.await(10, TimeUnit.SECONDS), "Both workers should be ready");
            start.countDown();
            assertThat(save.get(10, TimeUnit.SECONDS)).isSameAs(added);
            delete.get(10, TimeUnit.SECONDS);

            assertIds(repository.findAll(), "B001", "B003", "B004", "B005", "B100");
        } finally {
            workers.shutdownNow();
        }
    }

    private static void awaitStart(CountDownLatch ready, CountDownLatch start) throws InterruptedException {
        ready.countDown();
        assertTrue(start.await(10, TimeUnit.SECONDS), "Workers should receive the start signal");
    }

    private void assertSampleData() {
        List<Business> expected = sampleBusinesses();
        assertThat(repository.findAll()).usingRecursiveFieldByFieldElementComparator()
                .containsExactlyInAnyOrderElementsOf(expected);
        for (Business sample : expected) {
            assertThat(repository.findById(sample.getId())).hasValueSatisfying(found ->
                    assertThat(found).usingRecursiveComparison().isEqualTo(sample));
        }
    }

    private static List<Business> sampleBusinesses() {
        return List.of(
                new Business("B001", "Sahyadri Sweets", "Food",
                        "Traditional Maharashtrian sweets and snacks", "Surrey", "BC", "604-555-1001",
                        "info@sahyadrisweets.example", "https://example.com/sahyadri-sweets",
                        BusinessStatus.APPROVED),
                new Business("B002", "Marathi Cultural Academy", "Education",
                        "Marathi language and cultural education programs", "Langley", "BC", "604-555-1002",
                        "info@marathiacademy.example", "https://example.com/marathi-academy",
                        BusinessStatus.APPROVED),
                new Business("B003", "Desi Tech Solutions", "Technology",
                        "Software development and IT consulting services", "Vancouver", "BC", "604-555-1003",
                        "contact@desitech.example", "https://example.com/desi-tech",
                        BusinessStatus.PENDING),
                new Business("B004", "Maharashtra Catering", "Food",
                        "Vegetarian Maharashtrian catering for events", "Burnaby", "BC", "604-555-1004",
                        "hello@mahacatering.example", "https://example.com/maha-catering",
                        BusinessStatus.APPROVED),
                new Business("B005", "Sahyadri Accounting Services", "Professional Services",
                        "Accounting and bookkeeping services for small businesses", "Surrey", "BC", "604-555-1005",
                        "info@sahyadriaccounting.example", "https://example.com/sahyadri-accounting",
                        BusinessStatus.PENDING));
    }
}
