# SBC-101.1 repository regression baseline

## Expected repository behavior

The reusable JUnit 5 suite, `BusinessRepositoryContract`, exercises the `IBusinessRepository` API with independent fixtures. Lookup uses case-sensitive IDs and returns an empty result for unknown IDs, including the empty string when no record has that ID. `findAll` returns an independent list of records. Category and city searches match whole values case-insensitively, with no trimming or substring matching. Saving an existing ID replaces its values without creating another record. Deleting a missing or already deleted ID has no effect.

To run the same suite against PostgreSQL, add a concrete test class in `com.sbc.repository` that extends the contract and implements `createEmptyRepository()`. Give each test an isolated empty store and clean it up through the database test fixture. The contract checks field values and unordered results.

## In-memory behavior

- Each instance starts with the same five sample records. Reset discards changes and recreates those records with fresh objects.
- Writes exist only in the current repository instance. A fresh instance restores the original samples and has no access to those writes. Changes have no durable backing and are lost when the process exits.
- The list returned by `findAll` can be changed independently of the repository. Its elements, the search results, and the object returned by `save` all expose the stored mutable objects.
- Null lookup and delete IDs, a null save argument, and a null saved ID currently throw `NullPointerException`. The repository accepts an empty saved ID. With the standard samples, null category and city queries return empty results.
- A test releases a save and a delete on distinct IDs from a common gate and checks the final state after both finish. Their completion order is immaterial. Whole-repository snapshots, reset atomicity, and conflict resolution for operations on the same ID are outside that guarantee.

## Existing defects

- A saved record with a null category or city can make the corresponding search throw `NullPointerException`, even when the query could match other records. The repository accepts the record before the search fails.
- Changing a saved object's ID leaves the record under its old map key. Lookup by the old key returns an object showing the new ID. Lookup and deletion by the new ID miss it.

## PostgreSQL migration risks

- Use a unique, case-sensitive ID key and preserve save-as-upsert semantics. Confirm the intended validation rules for null IDs, empty IDs, and nullable fields before choosing database constraints and exception behavior.
- Preserve case-insensitive whole-value matching and significant whitespace. Database case folding and collation may differ from Java's `equalsIgnoreCase` for Unicode. The current contract uses ASCII fixture values.
- Verify that callers persist updates explicitly. The current service saves after mutating a retrieved record, while other consumers of the repository could rely on in-memory object aliasing.
- Test durability and concurrent writes with database-backed fixtures. Choose transaction boundaries and a policy for competing updates. Keep database test setup isolated from runtime seed data and reset behavior.

## Maven verification

| Run | Tests | Failures | Errors | Skipped |
| --- | ---: | ---: | ---: | ---: |
| Repository tests | 39 | 0 | 0 | 0 |
| Full suite, default test JVM arguments | 92 | 0 | 27 | 0 |
| Full suite, Mockito startup agent | 92 | 0 | 0 | 0 |

The first full run failed to initialize Mockito's inline mock maker because self-attachment failed in this environment. The successful rerun used Java 23 and supplied the cached Mockito 5.23.0 JAR via Surefire's `-DargLine=-javaagent:<path-to-mockito-core-jar>`. The project has no configured coverage report.
