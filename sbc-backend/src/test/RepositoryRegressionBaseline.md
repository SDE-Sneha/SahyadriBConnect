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

## Domain, service, and API review

| Existing suite | Coverage before this task |
| --- | --- |
| `BusinessServiceTest` | Creation with a generated 36-character ID, default PENDING status and explicit save. Detail updates with ID and status preservation and explicit save. Deletion, missing reads and deletes, list and individual search delegation, and all ten fields in the response mapping. Four allowed and three denied status transitions. |
| `BusinessControllerTest` | Controller delegation and response mapping for list, lookup, individual category and city filters, create, update, delete, and status actions. |
| `BusinessControllerIntegrationTest` | HTTP CRUD, deletion followed by lookup, request validation on create and update, four allowed transitions, three denied transitions, and 404 responses for missing reads, updates, deletes, and approval. |
| `BusinessRepositoryContract` via `InMemoryBusinessRepositoryContractTest` | Exact ID lookup, independent result lists, case-insensitive whole-value search, save and replacement, and idempotent repository deletion. |
| `InMemoryBusinessRepositoryTest` | Sample data and reset, isolation by repository instance, null and empty input behavior, mutable object aliasing and ID drift, and concurrent writes to distinct IDs. |

Reviewed `Business`, `BusinessStatus`, `BusinessRequest`, and `BusinessResponse` against the service and tests. The service assigns a version 4 UUID and PENDING status on creation. HTTP request validation requires name, category, city, and province and checks email format if supplied. The request carries eight editable fields. The response adds ID and status, and the existing service test asserts each of its ten fields.

## Regression gaps addressed

- Extended the creation test to check a canonical version 4 UUID, distinct IDs across two creates, all request fields, and explicit saves. Changed category and province in the existing update fixture so those assertions exercise actual changes. The test still verifies ID and status preservation and an explicit save.
- Added missing-record service tests for detail and status updates, each checking for `BusinessNotFoundException` and no save. Extended missing deletion coverage to verify no repository delete.
- Replaced seven standalone service status cases with parameterized coverage for all sixteen enum pairs and nine pairs involving null. The permitted transitions are PENDING to APPROVED or REJECTED, APPROVED to SUSPENDED, and SUSPENDED to APPROVED. The four permitted cases verify explicit saves. Every denied case verifies the exception, unchanged status, and zero saves.
- Added combined service search coverage for case-insensitive intersection, null stored fields, null or blank filters in either position, unmatched filters, and significant leading or trailing whitespace. Tests use the real in-memory repository and assert result IDs without assuming list order.

## Service, API, and authorization limitations

- Status updates query the same ID twice. The first lookup supplies the log message. The second supplies the record used for validation and persistence. Under concurrent writes the logged value may differ from the status used for validation.
- Service read-modify-save operations and the delete existence check have no explicit transaction boundary. The in-memory repository shares mutable records and allows concurrent field changes. A database implementation could lose competing updates or apply a status transition based on a stale read without an appropriate concurrency policy.
- Combined service search loads all businesses and filters them in Java when both filters are present. The MCP search tool uses that method. The REST list endpoint takes the category branch whenever the category parameter is present and ignores the city even if both are supplied. It also passes blank individual parameters through to the repository when selected.
- The business model, request, and response contain no ownership information. The controller and service have no owner or role checks for update, delete, or approve/reject/suspend operations. `SecurityConfig` configures CORS only, and the application has no Spring Security dependency or other application-level authorization checks for these endpoints. Deployment controls are outside this code review.

## Recommended next steps

- Reuse the repository contract against an isolated PostgreSQL fixture. Add database-specific durability and same-record concurrency tests and validate case folding, significant whitespace, and nullable fields before choosing constraints.
- Choose how to preserve seeded IDs such as `B001` alongside generated UUID strings, enforce stable IDs, and define transaction and conflict-handling behavior before adding persistence.
- Resolve ownership and moderation authorization requirements before exposing write endpoints. Decide how the REST and MCP search semantics should align and move combined filtering into the database implementation when appropriate.

## SBC-101.1 Maven verification

The confirmed `./mvnw clean verify` run on November 27, 2026, on branch `sbc-101-persistent-database` finished with **BUILD SUCCESS** in **3.865 seconds**.

| Suite | Tests | Failures | Errors | Skipped |
| --- | ---: | ---: | ---: | ---: |
| BusinessServiceTest | 45 | 0 | 0 | 0 |
| BusinessControllerTest | 11 | 0 | 0 | 0 |
| BusinessControllerIntegrationTest | 26 | 0 | 0 | 0 |
| InMemoryBusinessRepositoryContractTest | 26 | 0 | 0 | 0 |
| InMemoryBusinessRepositoryTest | 13 | 0 | 0 | 0 |
| **Total** | **121** | **0** | **0** | **0** |

The previous total was **92**. The baseline added **29 test invocations**, bringing the completed automated suite to **121**. Controller integration results reflect automated MockMvc coverage.

## Pending manual verification

| Area | Verification still pending |
| --- | --- |
| REST | Exercise the running HTTP API for CRUD, moderation, validation, and search. Check actual responses when both category and city are supplied. |
| Security | Verify authentication and authorization in the target environment, including anonymous, owner, non-owner, and administrator access to writes and moderation once those policies are defined. |
| Flutter | Exercise client flows for listing, searching, creating, and updating businesses, including validation and error display. |
| MCP | Invoke the registered business tools through an MCP client and verify lookup, optional search filters, and returned results. |
| AI | Exercise representative user prompts through the AI client and verify tool selection, arguments, and responses against the returned business data. |

## Historical repository baseline verification

| Run | Tests | Failures | Errors | Skipped |
| --- | ---: | ---: | ---: | ---: |
| Repository tests | 39 | 0 | 0 | 0 |
| Full suite, default test JVM arguments | 92 | 0 | 27 | 0 |
| Full suite, Mockito startup agent | 92 | 0 | 0 | 0 |

The first full run failed to initialize Mockito's inline mock maker because self-attachment failed in this environment. The successful rerun used Java 23 and supplied the cached Mockito 5.23.0 JAR via Surefire's `-DargLine=-javaagent:<path-to-mockito-core-jar>`. The project has no configured coverage report.
