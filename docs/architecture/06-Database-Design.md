# SBC-101.3 — Database design

PostgreSQL 17 is the source of truth for the web directory. The current `Business` has a string ID, one category, flat city/province, contacts and a four-state status. Keep `IBusinessRepository` at the adapter boundary and serialize UUIDs as strings. Map province to region and use child records for category and location collections. Add scoped, paginated queries for REST and MCP instead of exposing the prototype's unscoped reads. Preserve exact case-insensitive category/city convenience searches and partial case-insensitive web discovery. [ADR-001](ADR-001-DatabaseTechnologySelection.md) · [ADR-002](ADR-002-ProductArchitectureDecisions.md) · [Architecture impact](SBC-101.3-ArchitectureImpactAssessment.md) · [Product scope alignment](SBC-101.3-ProductScopeAlignmentAssessment.md)

## Tables and database constraints

Columns are `NOT NULL` with no default unless marked nullable or given a default. Every standalone `id` is a `uuid PRIMARY KEY DEFAULT gen_random_uuid()`. All FKs use `ON UPDATE NO ACTION` and `ON DELETE NO ACTION` unless specified. All timestamps are `timestamptz`. Use UTC sessions and UTC API serialization. Where listed, `created_at` and `updated_at` each default to `now()`. Application writes maintain `updated_at`.

| Table | Columns besides standalone ID | Keys and checks |
|---|---|---|
| `users` | `cognito_issuer varchar(255)`, `cognito_subject varchar(255)` (both nullable); `display_name text` nullable; `created_at`, `updated_at`; `deletion_started_at`, `deleted_at` nullable | Unique `(cognito_issuer, cognito_subject)`. Both identity fields must be present and nonblank while `deleted_at IS NULL`, and both must be null after deletion. A deleted row requires a deletion start at or before `deleted_at` and null `display_name`. |
| `businesses` | `owner_id uuid`; `name text`; `description text`, `phone text`, `email text`, `website text` nullable; `status text DEFAULT 'PENDING'`; `publication_consented_at timestamptz`; `publication_policy_version text`; `status_changed_at timestamptz DEFAULT now()`; `created_at`, `updated_at`; `deleted_at timestamptz` nullable; `version bigint DEFAULT 0` | FK owner → users. Status in `PENDING, APPROVED, REJECTED, SUSPENDED`. `version >= 0`. Name and policy version must be nonblank. At least one contact must be nonblank, using OR across `NULLIF(btrim(field), '') IS NOT NULL` for phone, email and website. Names and contacts may recur across listings. |
| `categories` | `parent_id uuid` nullable; `slug text`; `name text` | Self FK on parent. Unique slug, check slug against `^[a-z0-9]+(-[a-z0-9]+)*$`. Name must be nonblank. Check `parent_id <> id`. |
| `business_categories` | `business_id uuid`; `category_id uuid` | Composite PK `(business_id, category_id)`. FK business → businesses with cascade on hard delete. FK category → categories. |
| `business_locations` | `business_id uuid`; `country_code varchar(2)`; `region text` nullable; `city text`; `postal_code text`, `address_line_1 text`, `address_line_2 text` nullable; `is_primary boolean DEFAULT false` | FK business → businesses with cascade on hard delete. Country shape `^[A-Z]{2}$`. City and any supplied optional geography/address text must be nonblank. Line 2 requires line 1. Partial unique index permits one primary per business. |
| `business_status_history` | `business_id uuid`; `actor_user_id uuid`; `from_status text` nullable; `to_status text`; `business_version bigint`; `occurred_at timestamptz DEFAULT now()`; `reason text` nullable | FKs business → businesses and actor → users. Both statuses use the business status set for non-null values. Null source requires version 0 and target PENDING. A non-null source must differ from target and have version > 0. REJECTED and SUSPENDED targets require a nonblank reason with an explicit null check. Unique `(business_id, business_version)`. |
| `audit_logs` | `actor_user_id uuid` nullable for system events; `action text`; `target_type text`; `target_id uuid`; `outcome text DEFAULT 'SUCCESS'`; `occurred_at timestamptz DEFAULT now()`; `reason_code text` nullable | FK actor → users. Target type in `USER, BUSINESS, CATEGORY, ACCOUNT_DELETION_REQUEST`. Target UUID is a historical reference and survives target purge. Action and supplied reason code must be nonblank. Outcome equals SUCCESS for committed audit events. |
| `account_deletion_requests` | `user_id uuid`; `requested_at timestamptz DEFAULT now()`; `next_attempt_at timestamptz DEFAULT now()`; `attempt_count integer DEFAULT 0`; `lease_token uuid`, `lease_expires_at timestamptz`, `last_error_code text`, `completed_at timestamptz` nullable | FK user → users. Unique `user_id` makes repeated requests reuse the same job. Check attempt count ≥ 0, lease token and expiry are both null or both present, and completion requires a cleared lease and `completed_at >= requested_at`. A supplied error code must be nonblank. |

Use `btrim(value) <> ''` for nonblank database checks, with explicit presence checks where mandatory conditional text is nullable. Apply broader whitespace and field-length validation at the write boundary. Use trusted Cognito claims for identity and roles. Store public contacts separately from private profile data.

```mermaid
erDiagram
    users ||--o{ businesses : owns
    categories o|--o{ categories : parents
    businesses ||--o{ business_categories : classifies
    categories ||--o{ business_categories : labels
    businesses ||--o{ business_locations : has
    businesses ||--o{ business_status_history : records
    users ||--o{ business_status_history : acts
    users o|--o{ audit_logs : acts
    users ||--o| account_deletion_requests : requests
```

## Transactional service rules

- **Ownership and publication.** Derive owner from the authenticated account. Require at least one catalog category, one valid location, a valid public contact and explicit consent for the submitted public fields. Validate ISO 3166-1 alpha-2 membership and geography by country. Store postal codes as entered, including leading zeros. A supplied street address is intended for publication and requires consent. Keep location and category minimums in submission validation. All public reads, including detail and count, require `status = 'APPROVED' AND deleted_at IS NULL`. Project public fields explicitly. Ordinary owner reads are scoped to the owner and exclude soft-deleted rows.
- **Primary location and taxonomy.** Every aggregate write locks the business via its versioned parent update before editing children. Clear or delete the former primary before setting its replacement, and flush these steps in order. Before commit, require zero locations or exactly one primary. Serialize catalog hierarchy writes (for example, with one transaction-scoped advisory lock), and reject cycles using an ancestor walk in the same transaction. Use descendant-inclusive parent filters as the design default.
- **Moderation.** Create as PENDING with version 0 and a history entry. Admins can approve or reject PENDING, suspend APPROVED, or reinstate SUSPENDED. Owners explicitly resubmit REJECTED to PENDING. For APPROVED, changes to name, description, categories, locations (including primary selection) or public contacts return the listing to PENDING immediately. Refresh consent when the submitted public fields change. Ownership is fixed for MVP. Suspended listings remain hidden until admin action. Approval and resubmission revalidate publication requirements. Keep rejection and suspension reasons private.
- **Atomic writes.** Check expected version for edits, soft deletes and moderation. Perform a single version increment on the parent per mutation, including category-only and location-only changes. Use a version-qualified update or an equivalent ORM update that checks the client version and advances it even for child-only mutations. Stale writes return conflict. Set `status_changed_at` only for transitions and append status history plus any administrative audit in the same transaction. Soft deletion sets `deleted_at` and advances version without changing moderation status. Runtime access to history and audit is append-only, with controlled purge access.
- **Account deletion.** Lock the user row before protected mutations and recheck deletion state inside the transaction. For mutations involving a listing and multiple users, lock user rows in UUID order before the business. Request deletion atomically by setting `deletion_started_at`, soft-deleting all live owned listings with version increments, and inserting the job and audit event. Deny account provisioning and protected actions for that identity during deletion. Workers claim due jobs using row locks and `SKIP LOCKED`, commit a bounded lease and increment the attempt count before calling Cognito. On failure, clear the lease, save a sanitized error code and schedule backed-off retry. Expired leases can be reclaimed, and only the current lease token can finalize or reschedule. Use an immutable Cognito account lookup, verify issuer/subject, and treat verified absence as success on retry. After Cognito deletion, atomically purge owned listing content and children, remove associated history before hard-deleting its business rows, scrub the user identity/profile, set `deleted_at` and complete the request. Retain UUID-only user tombstones for audit and history on other businesses as allowed by retention policy. Provision identities only for active Cognito accounts so a stale token cannot recreate an erased account.

## Indexes and query shapes

These are additional indexes. PostgreSQL supplies indexes for primary keys and unique constraints. Use fixed visibility literals or equivalent predicates the planner can match for partial indexes. B-tree unless noted. [PostgreSQL partial indexes](https://www.postgresql.org/docs/17/indexes-partial.html) · [PostgreSQL trigram indexes](https://www.postgresql.org/docs/17/pgtrgm.html)

| Table | Index keys and predicate | Query |
|---|---|---|
| `businesses` | `(lower(name), id) WHERE status = 'APPROVED' AND deleted_at IS NULL` | Stable public browse |
| `businesses` | GIN on `(lower(name) \|\| ' ' \|\| lower(coalesce(description, '')))` with `gin_trgm_ops`, same public predicate | Case-insensitive keyword substring |
| `businesses` | `(owner_id, updated_at DESC, id DESC)` | Owner listings and account purge lookup, with live filter for ordinary reads |
| `businesses` | `(status, status_changed_at, id) WHERE deleted_at IS NULL` | Moderation queue by status, oldest first |
| `categories` | `(parent_id, id)` and `(lower(name), id)` | Hierarchy traversal and legacy label lookup |
| `business_categories` | `(category_id, business_id)` | Category matches to listings |
| `business_locations` | `UNIQUE (business_id) WHERE is_primary`; `(business_id, id)` | Primary constraint and all locations for one business |
| `business_locations` | `(country_code, lower(region), business_id)`; `(lower(city), business_id)`; GIN on `lower(city)` with `gin_trgm_ops` | Country/region browse, exact city and city substring |
| `audit_logs` | `(target_type, target_id, occurred_at DESC, id DESC)` | Audit review by target |
| `account_deletion_requests` | `(next_attempt_at, id) WHERE completed_at IS NULL` | Due work, with lease eligibility checked in the query |

Use separate category and geography `EXISTS` predicates. Apply all geography conditions to the same location row. Use the same predicates for counts and page business IDs before hydrating child collections. Escape LIKE metacharacters in substring inputs. Read status history by business and version using its unique index. Validate plans on representative PostgreSQL data before adding further indexes.

## Flyway and implementation readiness

1. In `V1__create_directory_schema.sql`, enable `pg_trgm` and create tables in dependency order as listed above, followed by indexes. Use a migration role for DDL and Hibernate schema validation for the application.
2. Seed the approved catalog with stable UUIDs in a later data migration. Keep deterministic B001–B005 replacement fixtures in development and tests. Confirm whether real records or external legacy IDs exist before production cutover. If found, plan an explicit import with verified ownership, consent and ID mapping. Quarantine unresolved records.
3. On PostgreSQL 17, verify clean and repeat Flyway runs, constraints, repository behavior, concurrent child edits and primary swaps, rollback of history/audit, public filters and deletion retries after failures between Cognito and PostgreSQL.

**SBC-101.4 can begin with the schema and repository foundation.** ADR-002 is proposed. Confirm the exact material fields, parent-filter behavior and public address projection before delivering those features. Approve retention and audit redaction rules before enabling irreversible erasure in production. Confirm whether legacy data needs import before cutover. These decisions can use the schema above.
