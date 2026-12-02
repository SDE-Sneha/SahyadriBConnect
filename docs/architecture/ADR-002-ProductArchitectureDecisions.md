# ADR-002 — Product Architecture Decisions

## 1. Document Control

| Attribute | Details |
|---|---|
| Product | Sahyadri BConnect |
| Organization | KAPS Technology Inc. |
| ADR ID | ADR-002 |
| Title | Product Architecture Decisions |
| Version | 1.0 |
| Date | November 30, 2026 |
| Status | Proposed — Pending Product Owner Approval |
| Related User Story | SBC-101.3 — Design Database Schema and Indexes |
| Feature Branch | sbc-101-persistent-database |
| Related ADR | ADR-001 — Database Technology Selection |
| Architecture Assessment Commit | 4fad54c037a191705bebb2cb2e68c7276392b3f3 |
| Decision Owner | Product Owner |
| Reviewers | Product Owner, Technical Lead |

## 2. Table of Contents

1. Document Control
2. Table of Contents
3. Context and Background
4. Product Vision
5. Target Customers
6. Architecture Principles
7. Commercial MVP Scope
8. Product Architecture Decisions
9. User Identity and Authorization
10. Database Architecture
11. Business Lifecycle Management
12. REST API Architecture
13. Frontend Architecture
14. MCP and AI Architecture
15. Security and Privacy
16. Infrastructure and Deployment
17. Testing and Quality Assurance
18. Monetization Strategy
19. Alternatives Considered
20. Implementation Roadmap
21. Effort Estimation
22. Risks and Mitigation
23. Consequences
24. Acceptance Criteria
25. Outstanding Decisions
26. References
27. Approval and Revision History

## 3. Context and Background

Sahyadri BConnect is being developed as a commercial business discovery and community directory platform under KAPS Technology Inc.

The existing application provides a prototype foundation using Spring Boot, Flutter, AWS Cognito, an in-memory business repository and MCP-based business discovery.

The architecture impact assessment identified limitations that must be addressed before commercial deployment:

- Non-persistent business storage.
- Missing persistent application user profiles.
- Insufficient backend authentication and authorization.
- Missing business ownership enforcement.
- Public exposure of unpublished business records.
- Inconsistent REST and MCP visibility rules.
- Inconsistent Flutter token usage.
- Flat category and location models.
- Missing database transaction and concurrency controls.
- Missing executable CI/CD workflows.
- Incomplete production deployment and recovery procedures.

The target architecture shall prioritize logical product requirements, security, maintainability and scalability rather than preserving limitations of the prototype.

Existing implementation and regression tests may be intentionally modified when required to satisfy approved product requirements.

## 4. Product Vision

Create a trusted, accessible and scalable digital platform that connects consumers with regional businesses, independent professionals and service providers.

The platform shall:

- Help consumers discover relevant local businesses.
- Enable business owners to establish and manage their digital presence.
- Support trusted and moderated business listings.
- Provide free access to general business discovery.
- Support regional expansion across Canada and the United States.
- Establish a foundation for future subscriptions, promotions and premium services.
- Enable structured AI-assisted business discovery in future releases.

### 4.1 Geographic Strategy

| Phase | Target Geography |
|---|---|
| Initial pilot | Metro Vancouver, British Columbia |
| Regional expansion | Additional British Columbia communities |
| Canadian expansion | Calgary, Edmonton, Toronto and other markets |
| United States expansion | Seattle and additional regional markets |
| Long-term | North American business discovery platform |

The initial geographic market is proposed and requires product owner confirmation.

The database shall support international expansion from the beginning without requiring international deployment infrastructure for the initial launch.

## 5. Target Customers

| Persona | Description | Primary Value |
|---|---|---|
| Guest consumer | Unauthenticated visitor | Discover businesses without registration |
| Registered consumer | Authenticated platform user | Personalized and future membership features |
| Business owner | Independent professional or business operator | Manage business listings and increase visibility |
| Administrator | Authorized platform operator | Moderate listings and maintain platform trust |
| Platform operator | KAPS operational team | Manage deployment, security and business operations |

Business owners are the proposed primary future paying customers.

General business discovery shall remain free for consumers.

## 6. Architecture Principles

| ID | Principle |
|---|---|
| AP-001 | Product requirements take precedence over prototype limitations. |
| AP-002 | Security and privacy are fundamental architecture requirements. |
| AP-003 | Backend services enforce authorization and business rules. |
| AP-004 | PostgreSQL is the authoritative store for application data. |
| AP-005 | AWS Cognito is the identity provider. |
| AP-006 | REST and MCP share consistent public visibility policies. |
| AP-007 | Database migrations are version-controlled and repeatable. |
| AP-008 | Development proceeds through independently testable increments. |
| AP-009 | Architecture supports expansion without premature overengineering. |
| AP-010 | Existing valid behavior is protected by regression tests. |
| AP-011 | Intentional breaking changes require documented acceptance criteria. |
| AP-012 | Production deployments require monitoring, recovery and rollback procedures. |
| AP-013 | Personal information is collected and retained only as necessary. |
| AP-014 | Automated tests accompany each implementation feature. |

## 7. Commercial MVP Scope

### 7.1 Essential Commercial Launch Capabilities

| Capability | Priority | Proposed Scope |
|---|---|---|
| Public business directory | P0 | Anonymous browsing of approved businesses |
| Authentication | P0 | Cognito registration, login, verification and recovery |
| Application users | P0 | Persistent identity-linked profiles |
| Business management | P0 | Create, view, update and soft delete |
| Business ownership | P0 | Owner-scoped access |
| Categories | P0 | Hierarchical catalog and multiple category assignments |
| Locations | P0 | Structured geography and multiple locations |
| Moderation | P0 | Approve, reject, suspend and restore |
| Material-edit handling | P0 | Reapproval policy for significant changes |
| Rejected listing correction | P0 | Owner correction and resubmission |
| Search | P0 | Keyword, category and geographic filters |
| Pagination | P0 | Bounded server-side pagination and sorting |
| Reporting | P0 | Basic inappropriate-listing reporting and operational handling |
| Administration | P0 | Minimum usable moderation workflow |
| Security | P0 | Authentication, authorization and public data isolation |
| Privacy | P0 | Privacy controls and account deletion process |
| Audit | P0 | Administrative action history |
| Concurrency | P0 | Optimistic locking |
| Deployment | P0 | Secure web deployment and staging |
| Testing | P0 | Automated, integration and release regression |
| Monitoring | P0 | Essential operational monitoring |
| Launch metrics | P0 | Basic adoption and operational measurements |
| Pilot support | P0 | Business onboarding and support procedures |

P0 represents a proposed commercial launch requirement, not necessarily a requirement for the first internal alpha.

### 7.2 Scope Requiring Further Product Review

| Capability | Proposed Priority | Decision Required |
|---|---|---|
| Business images | P1 | Determine minimum launch image requirements |
| Business operating hours | P1 | Determine whether essential for initial business categories |
| Advanced administrator dashboard | P1 | Minimum workflow versus full dashboard |
| Profile editing | P1 | Determine editable profile attributes |
| Android and iOS store publication | P1 | Web-first versus concurrent release |
| Public MCP access | P1 | Determine external exposure and abuse controls |

### 7.3 Deferred Capabilities

| Capability | Proposed Release |
|---|---|
| Business subscription payments | Monetization release |
| Consumer premium memberships | Future release |
| Discounts and offer redemption | Future release |
| Featured paid listings | Monetization release |
| Consumer reviews and ratings | Future release |
| Business favorites | Future release |
| Advanced analytics | Future release |
| Multiple owners and delegated staff | Future release |
| Business claiming workflows | Future release |
| Geocoding and radius search | Future release |
| Semantic search | Future release |
| Ollama conversational AI | Future release |
| Multi-region infrastructure | Scale-driven release |
| Automated moderation | Future release |

Deferred functionality shall not introduce unnecessary implementation complexity into the initial MVP.

## 8. Product Architecture Decisions

| Decision ID | Area | Proposed Decision | Rationale |
|---|---|---|---|
| PAD-001 | Launch strategy | Web-first regional launch | Reduce initial release complexity |
| PAD-002 | Consumer access | Free anonymous directory browsing | Reduce discovery barriers |
| PAD-003 | Authentication | AWS Cognito | Centralized identity management |
| PAD-004 | Application identity | Cognito issuer and subject linked to internal UUID | Stable application identity |
| PAD-005 | Authorization | Role-based and resource-level authorization | Prevent unauthorized access |
| PAD-006 | Business ownership | One primary owner per business initially | Simplify ownership management |
| PAD-007 | Database | PostgreSQL 17 | Relational integrity and structured search |
| PAD-008 | Backend | Java 23 and Spring Boot | Preserve selected technology stack |
| PAD-009 | Persistence | Spring Data JPA and Hibernate | Maintainable relational persistence |
| PAD-010 | Migrations | Flyway | Controlled schema evolution |
| PAD-011 | Primary keys | Native PostgreSQL UUID | Stable identifiers and future integration |
| PAD-012 | Categories | Hierarchical, many-to-many | Flexible classification |
| PAD-013 | Locations | One-to-many structured locations | Support regional and international businesses |
| PAD-014 | Public visibility | Approved, non-deleted listings only | Protect directory trust |
| PAD-015 | Moderation | Administrator-controlled lifecycle | Maintain listing quality |
| PAD-016 | Deletion | Soft deletion with controlled purge policy | Preserve lifecycle integrity |
| PAD-017 | Concurrency | Optimistic locking | Prevent lost updates |
| PAD-018 | Audit | Transactional administrative audit records | Accountability |
| PAD-019 | Search | Database-level filtering and pagination | Performance and consistency |
| PAD-020 | Frontend | Flutter shared codebase | Web and mobile reuse |
| PAD-021 | API | Versioned contract documentation | Controlled client integration |
| PAD-022 | MCP | Shared approved-only public query path | Prevent information disclosure |
| PAD-023 | AI chat | Defer Ollama production integration | Limit launch complexity |
| PAD-024 | Hosting | Managed PostgreSQL, AWS RDS preferred | Operational reliability |
| PAD-025 | CI/CD | GitHub Actions | Automated quality and release gates |
| PAD-026 | Testing | PostgreSQL Testcontainers | Real database verification |
| PAD-027 | Monetization | Future business-owner subscriptions | Validate adoption before billing |
| PAD-028 | Privacy | Data minimization and deletion procedures | Protect personal information |
| PAD-029 | Observability | Structured logs, health and operational alerts | Production support |
| PAD-030 | Compatibility | Coordinated API and Flutter release if no legacy clients exist | Simplify prototype migration |

All decisions remain proposed until formally reviewed and approved.

## 9. User Identity and Authorization

### 9.1 Identity Architecture

AWS Cognito shall manage:

- Authentication.
- Password management.
- Email verification.
- Password recovery.
- Token issuance.
- Global role or group membership.

PostgreSQL shall manage:

- Internal application user UUID.
- Cognito issuer and subject.
- Required application profile attributes.
- Business ownership relationships.
- Application account lifecycle.
- Audit references.

The application shall not store Cognito passwords, refresh tokens or unnecessary authentication secrets in PostgreSQL.

### 9.2 Authorization Model

Use role-based access control combined with resource-level authorization.

Global roles shall initially be derived from trusted Cognito groups or another explicitly approved role authority.

Business ownership shall be determined from PostgreSQL relationships.

### 9.3 Permission Matrix

| Operation | Guest | Consumer | Owner | Admin |
|---|---|---|---|---|
| Browse approved businesses | Yes | Yes | Yes | Yes |
| Search approved businesses | Yes | Yes | Yes | Yes |
| View own profile | No | Yes | Yes | Yes |
| Create business listing | No | No* | Yes | By policy |
| View own pending listing | No | No | Yes | Yes |
| Edit own business | No | No | Yes | By policy |
| Delete own business | No | No | Yes | By policy |
| Modify another owner's listing | No | No | No | By policy |
| Approve business | No | No | No | Yes |
| Reject business | No | No | No | Yes |
| Suspend business | No | No | No | Yes |
| Restore suspended business | No | No | No | Yes |
| View private moderation information | No | No | Own only | Yes |
| View administrative audit records | No | No | No | Authorized admin only |
| Report inappropriate listing | By policy | Yes | Yes | Yes |

*The process through which a registered consumer becomes a business owner requires approval. Owner onboarding should not grant administrative privileges.

### 9.4 Authorization Requirements

- Validate JWT signature, issuer, expiry, token use and intended application client.
- Use Cognito access tokens for protected API operations.
- Never trust client-supplied owner identifiers or roles.
- Resolve ownership from authenticated application identity.
- Prevent cross-owner reads and mutations.
- Enforce permissions at the backend service and query layers.
- Prevent unauthorized access through direct resource identifiers.
- Apply consistent authorization across REST and MCP.

## 10. Database Architecture

### 10.1 Technology Stack

| Component | Selected or Proposed Technology |
|---|---|
| Database | PostgreSQL 17 |
| Persistence | Spring Data JPA |
| ORM | Hibernate |
| Schema migration | Flyway |
| Connection pooling | HikariCP |
| Local database | Docker Compose |
| Integration database | PostgreSQL Testcontainers |
| Production database | Managed PostgreSQL, AWS RDS preferred |
| Primary key | UUID |
| Timestamp storage | PostgreSQL TIMESTAMPTZ |
| Wire timestamp standard | UTC ISO 8601 |

### 10.2 Core Database Entities

| Entity | Responsibility |
|---|---|
| users | Persistent application identities |
| businesses | Business listing and ownership |
| categories | Hierarchical category catalog |
| business_categories | Business-category associations |
| business_locations | Structured business locations |
| business_status_history | Business lifecycle history |
| audit_logs | Administrative audit records |

These seven tables establish the proposed core persistence foundation.

Additional commercial requirements, such as listing reports, media and operating hours, may require additional tables after product scope approval.

### 10.3 Entity Relationships

| Parent Entity | Child Entity | Relationship |
|---|---|---|
| users | businesses | One-to-many |
| businesses | business_locations | One-to-many |
| businesses | business_categories | One-to-many |
| categories | business_categories | One-to-many |
| categories | categories | Optional self-referencing hierarchy |
| businesses | business_status_history | One-to-many |
| users | business_status_history | One-to-many actor relationship |
| users | audit_logs | One-to-many actor relationship |

### 10.4 Database Design Requirements

- Native UUID identifiers.
- Foreign key constraints.
- Unique identity constraints.
- Unique business-category associations.
- Explicit nullability and validation rules.
- Country-aware location validation.
- Postal codes stored as text.
- Controlled category hierarchy without cycles.
- Deterministic primary-location selection.
- Transactional business updates.
- Creation and modification timestamps.
- Soft deletion timestamps.
- Optimistic locking version.
- Query-driven indexes.
- Stable pagination and distinct business counts.
- Production sample-data isolation.

Detailed columns, constraints, indexes and migration SQL shall be defined in the Database Design document.

### 10.5 Data Migration

The prototype contains sample business identifiers such as B001–B005.

These shall be replaced with deterministic UUID fixtures for development and testing.

Before production cutover, confirm whether any real business data or external clients exist.

If real data exists:

- Export and preserve existing records.
- Resolve legitimate business ownership.
- Map existing categories and locations.
- Quarantine unresolved records.
- Preserve required external identifiers.
- Re-estimate migration and compatibility work.

Do not infer ownership solely from business contact email addresses.

## 11. Business Lifecycle Management

### 11.1 Business Statuses

| Status | Description | Publicly Visible |
|---|---|---|
| PENDING | Awaiting moderation | No |
| APPROVED | Approved for publication | Yes, unless deleted |
| REJECTED | Rejected during moderation | No |
| SUSPENDED | Temporarily removed from publication | No |

### 11.2 Proposed State Transitions

| Current Status | Next Status | Authorized Actor |
|---|---|---|
| PENDING | APPROVED | Administrator |
| PENDING | REJECTED | Administrator |
| APPROVED | SUSPENDED | Administrator |
| SUSPENDED | APPROVED | Administrator |
| REJECTED | PENDING | Business owner through resubmission |
| APPROVED | PENDING | Business owner through material edit |

The final two transitions are new product proposals beyond the original architecture assessment and require additional implementation and testing.

### 11.3 Material-Edit Policy

Changes that may significantly affect listing accuracy or trust should require reapproval.

Candidate material changes include:

- Business name.
- Business category.
- Business location.
- Ownership.
- Website or contact information.
- Substantial changes to business description.

The exact material-field list requires approval.

For the initial implementation, a materially changed listing may become PENDING and temporarily disappear from public discovery.

Maintaining a separate approved published revision while changes await moderation is an alternative that requires additional design and estimation.

### 11.4 Status History

Every successful status transition shall record:

- Business identifier.
- Previous status.
- New status.
- Acting user.
- Event timestamp.
- Reason where required.

Status changes and their history shall be committed atomically.

### 11.5 Soft Deletion

Deleted businesses shall:

- Be excluded from public discovery.
- Be excluded from ordinary owner and MCP queries.
- Reject ordinary updates.
- Retain required lifecycle and audit references.
- Be eligible for controlled permanent deletion according to the approved retention policy.

Soft deletion does not replace privacy-related erasure requirements.

### 11.6 Concurrency

Business mutations shall use optimistic locking.

Stale edits, deletes and moderation operations shall return a documented conflict response.

Failed or rolled-back transactions shall not create successful status-history or audit records.

## 12. REST API Architecture

### 12.1 Proposed API Groups

| API Group | Endpoint | Access |
|---|---|---|
| Public directory | GET /api/businesses | Public |
| Public detail | GET /api/businesses/{id} | Public |
| Categories | GET /api/categories | Public |
| Current user | GET /api/users/me | Authenticated |
| Owner listings | GET /api/businesses/my | Owner |
| Owner detail | GET /api/businesses/my/{id} | Owner |
| Create business | POST /api/businesses | Owner |
| Update business | PUT /api/businesses/{id} | Owner |
| Delete business | DELETE /api/businesses/{id} | Owner |
| Admin review | GET /api/admin/businesses | Admin |
| Admin detail | GET /api/admin/businesses/{id} | Admin |
| Approve | PUT /api/businesses/{id}/approve | Admin |
| Reject | PUT /api/businesses/{id}/reject | Admin |
| Suspend | PUT /api/businesses/{id}/suspend | Admin |

Resubmission, restore, reporting and account-deletion contracts shall be finalized in the API Documentation.

### 12.2 API Standards

- JSON request and response bodies.
- UUID identifiers serialized as strings.
- Explicit public and private response projections.
- Structured category and location collections.
- Bounded, zero-based pagination.
- Allowlisted sorting fields.
- Stable UUID tie-breaker for sorting.
- Consistent validation and error responses.
- Database-level filtering.
- Version requirements for mutations.
- No private moderation information in public responses.

### 12.3 HTTP Response Standards

| HTTP Status | Purpose |
|---|---|
| 200 | Successful retrieval or update |
| 201 | Resource created |
| 204 | Successful deletion without response body |
| 400 | Invalid request or validation failure |
| 401 | Missing or invalid authentication |
| 403 | Authenticated user lacks required permission |
| 404 | Resource absent or not visible to requesting user |
| 409 | Stale version or documented state conflict |
| 429 | Rate limit exceeded |
| 500 | Unexpected server error |

Cross-owner resource access should return a consistent 404 response where necessary to avoid disclosing resource existence.

### 12.4 Search Requirements

- Keyword search.
- Category filtering.
- City filtering.
- Region filtering.
- Country filtering.
- Combined filters using AND semantics.
- Case-insensitive discovery where appropriate.
- Same-location matching for combined geographic predicates.
- Stable sorting.
- Distinct results and accurate counts.
- Bounded page sizes.

Whether parent-category filtering includes all descendants requires explicit approval.

## 13. Frontend Architecture

Flutter shall remain the shared frontend technology for web, Android and iOS.

### 13.1 Commercial Web Capabilities

| Module | Required Capability |
|---|---|
| Public directory | Guest browsing |
| Authentication | Registration, login and recovery |
| Home | Business discovery and category navigation |
| Business list | Server-side search, filters and pagination |
| Business detail | Category, location and contact information |
| Add business | Structured business submission |
| Edit business | Versioned editing and validation |
| My businesses | Owner-scoped listing management |
| Profile | Persistent application identity |
| Moderation | Minimum usable administrator workflow |
| Reporting | Listing reporting and acknowledgement |
| Privacy | Required notices and account deletion process |
| Error handling | Loading, empty, error and conflict states |

### 13.2 Frontend Requirements

- Standardize protected requests on Cognito access tokens.
- Permit anonymous public API requests.
- Use shared networking and error-handling components.
- Parse structured category and location responses.
- Preserve user-entered data during recoverable failures.
- Handle stale-version conflicts.
- Prevent stale search responses from replacing newer results.
- Maintain accessible loading and validation feedback.
- Preserve valid existing authentication and navigation behavior.

### 13.3 Native Mobile Release

Android and iOS shall remain supported development targets.

Store publication is proposed as a subsequent release after the commercial web launch unless concurrent release is explicitly approved.

Native release requires separate store compliance, privacy, device testing and publication acceptance.

## 14. MCP and AI Architecture

### 14.1 MCP Decision

Retain the existing MCP integration as a controlled business discovery capability.

The following existing tools shall be preserved where practical:

- get_business
- search_businesses
- get_businesses_by_category
- get_businesses_by_city

### 14.2 MCP Security

MCP shall:

- Use the same public visibility policy as REST.
- Return approved, non-deleted businesses only.
- Use explicit public response projections.
- Exclude private owner and moderation information.
- Enforce bounded result sizes.
- Validate identifiers and filters.
- Return safe error responses.
- Support required session and browser-origin controls.

Public internet exposure of MCP requires a separate security and abuse-control review.

### 14.3 Ollama

Ollama conversational AI is deferred from the commercial MVP.

The current assessment did not identify an active production-ready Ollama integration.

Future AI integration shall require separate evaluation of:

- Model hosting and cost.
- Prompt injection.
- Data leakage.
- Hallucinated business information.
- Tool authorization.
- Availability and timeouts.
- Monitoring and usage limits.

## 15. Security and Privacy

### 15.1 Security Requirements

| Control | Requirement |
|---|---|
| Authentication | Verified Cognito access tokens |
| Authorization | Role and ownership enforcement |
| Transport security | HTTPS |
| Database access | Private network and restricted credentials |
| Secrets | Managed outside source control |
| Input validation | Server-side validation |
| Public visibility | Approved-only query enforcement |
| Audit | Important administrative operations |
| Concurrency | Optimistic locking |
| CORS | Explicit environment-specific origins |
| Rate limiting | Public and protected endpoint abuse controls |
| Error handling | No sensitive internal details |
| Dependencies | Vulnerability and support-policy review |
| Logging | Exclude tokens, passwords and unnecessary personal data |
| Backup | Verified backup and restoration procedures |

### 15.2 Privacy Requirements

The platform shall establish:

- Privacy policy.
- Terms of use.
- Personal information inventory.
- Data collection and consent requirements.
- Account deletion procedures.
- Business listing removal procedures.
- Data retention and purge policies.
- Administrative access controls.
- Security incident response procedures.
- Appropriate third-party service disclosures.

Applicable Canadian and United States privacy requirements shall be reviewed before expansion into the corresponding markets.

Legal compliance shall be validated separately from this architecture decision.

### 15.3 Audit Requirements

Audit records shall include the minimum necessary:

- Actor identifier.
- Action.
- Target identifier.
- Timestamp.
- Outcome.
- Reason where appropriate.

Audit records shall not contain passwords, tokens or unnecessary sensitive payloads.

## 16. Infrastructure and Deployment

### 16.1 Proposed Environments

| Environment | Purpose |
|---|---|
| Local | Developer implementation and debugging |
| Test | Isolated automated integration tests |
| Staging | Release verification and recovery rehearsal |
| Production | Commercial application |

### 16.2 Deployment Technology

| Component | Proposed Approach |
|---|---|
| Source control | GitHub |
| CI/CD | GitHub Actions |
| Local database | Docker Compose |
| Backend packaging | Containerized Spring Boot application |
| Database | Managed PostgreSQL |
| Preferred database provider | AWS RDS |
| Frontend hosting | AWS-compatible static hosting and CDN |
| Authentication | AWS Cognito |
| Secrets | Managed secret storage |
| Monitoring | Application logs, metrics and alerts |
| Backups | Managed database backups and tested restoration |

The final backend hosting service and infrastructure configuration require cost and deployment evaluation.

### 16.3 Java Runtime

Java 23 remains the currently selected project version.

Java 23 is a non-LTS release. Its security patch availability, runtime image support and production support policy must be reviewed before commercial deployment.

Any migration to an LTS version shall be handled as a separate approved technology decision.

### 16.4 Release Strategy

- Validate every release through automated quality gates.
- Deploy to staging before production.
- Run authenticated REST and MCP smoke tests.
- Verify database migrations.
- Rehearse backup restoration.
- Document rollback procedures.
- Coordinate backend and Flutter contract changes.
- Avoid rollback to an in-memory backend after persistent writes have been accepted.

## 17. Testing and Quality Assurance

### 17.1 Historical Regression Baseline

| Test Category | Recorded Baseline |
|---|---:|
| Backend Maven tests | 121 |
| Flutter widget tests | 151 |
| Chrome integration tests | 4 |
| Chrome checkpoints | 72 |
| Manual authentication checks | 14 |

These are historical recorded results, not newly executed test results from the architecture assessment.

The original baseline shall remain preserved.

### 17.2 Required Testing Layers

| Testing Layer | Coverage |
|---|---|
| Unit tests | Domain rules, validation and service behavior |
| Repository contract tests | Persistent repository behavior |
| Database integration tests | PostgreSQL, Flyway, constraints and durability |
| Security integration tests | Authentication, roles and ownership |
| REST integration tests | Contracts, validation and visibility |
| Concurrency tests | Stale writes and transaction integrity |
| Flutter widget tests | Forms, state and navigation |
| Flutter integration tests | Complete user journeys |
| MCP tests | Tool calls, visibility and errors |
| Manual regression | Web and mobile workflows |
| Deployment smoke tests | Staging and production verification |
| Recovery tests | Backup restoration and rollback |

### 17.3 Mandatory Release Gates

- No unresolved critical security defects.
- No unauthorized cross-owner access.
- No public exposure of unpublished or deleted listings.
- All required automated tests passing.
- Database migrations verified.
- Persistence verified after restart.
- Concurrent update handling verified.
- Core Flutter workflows verified.
- REST and MCP visibility consistency verified.
- Backup restoration successfully rehearsed.
- Privacy and operational requirements reviewed.
- Product owner release approval recorded.

## 18. Monetization Strategy

The proposed initial business model is a free consumer directory with future paid business-owner services.

### 18.1 Initial Launch

- Free consumer browsing.
- Business-owner onboarding.
- Basic business listings.
- Market validation.
- Business and consumer adoption measurement.

### 18.2 Future Monetization

| Revenue Stream | Proposed Customer |
|---|---|
| Premium business subscriptions | Business owners |
| Featured listings | Business owners |
| Promotional campaigns | Business owners |
| Advanced business analytics | Business owners |
| Consumer premium memberships | Consumers |
| Partner offers | Participating businesses |
| Regional sponsorships | Business partners |

Pricing, billing, discount funding and subscription benefits require separate commercial approval.

Payment processing and subscription implementation are excluded from the initial architecture scope.

## 19. Alternatives Considered

| Decision Area | Alternative | Reason Not Selected Initially |
|---|---|---|
| Database | Continue in-memory storage | No durable commercial data |
| Database | S3 JSON storage | Limited relational integrity and concurrent updates |
| Database | DynamoDB | More complex relationship and query modeling for current requirements |
| Database | MongoDB | Relational constraints better match the proposed domain |
| Authentication | Custom authentication server | Increased security and operational responsibility |
| Architecture | Distributed microservices | Premature operational complexity |
| Frontend | Separate web and native applications | Increased development and maintenance effort |
| Launch | Concurrent international launch | Increased operational and commercial risk |
| Launch | Mandatory native store release | Delays initial market validation |
| Monetization | Implement billing before pilot | Unvalidated willingness to pay |
| AI | Production conversational AI at initial launch | Additional security, cost and quality requirements |

The proposed initial backend architecture is a modular monolith with clearly separated responsibilities.

## 20. Implementation Roadmap

| Phase | Workstream | Exit Criteria |
|---|---|---|
| 0 | Product and architecture approval | ADR, scope and contracts approved |
| 1 | Database foundation | PostgreSQL, Flyway and integration fixtures operational |
| 2 | Identity and ownership | Persistent users and owner authorization verified |
| 3 | Business domain | Categories, locations and lifecycle implemented |
| 4 | Security and data integrity | Visibility, auditing, deletion and concurrency verified |
| 5 | REST and MCP | Consistent documented discovery contracts |
| 6 | Flutter integration | Core guest and owner workflows operational |
| 7 | Internal alpha | Core architecture regression passing |
| 8 | Private beta | Pilot businesses onboarded with required safeguards |
| 9 | Commercial readiness | Privacy, moderation, reporting and operations complete |
| 10 | Public web launch | Release acceptance and production verification |
| 11 | Native mobile release | Android and iOS release acceptance |
| 12 | Monetization | Approved commercial billing features |
| 13 | Regional expansion | Market and operational readiness confirmed |

Feature IDs, individual user stories and task estimates shall be reconciled with the existing GitHub backlog.

Each implementation phase shall include its own testing and documentation.

## 21. Effort Estimation

### 21.1 Architecture Implementation Baseline

| Workstream | Existing Files | New Files | Hours |
|---|---:|---:|---:|
| Backend application | 13 | 15 | 99 |
| Flutter application | 15 | 4 | 78 |
| Database and infrastructure | 2 | 5 | 40 |
| Existing regression adaptations | 18 | 0 | 57 |
| New automated tests | 0 | 8 | 42 |
| Manual regression | 0 | 0 | 24 |
| Documentation | 22 | 0 | 37 |
| **Total** | **70** | **32** | **377** |

The architecture assessment identified 102 affected or proposed files.

### 21.2 Commercial Launch Estimate

| Workstream | Estimated Hours |
|---|---:|
| Architecture implementation | 377 |
| Additional commercial web requirements | 184–310 |
| **Commercial web launch** | **561–687** |
| Web launch with 20% contingency | 673–824 |
| Optional concurrent native release | 24–42 |
| **Web and native launch before contingency** | **585–729** |
| Web and native launch with 20% contingency | 702–875 |

### 21.3 Planning Assumptions

The estimates assume:

- Coordinated backend and Flutter deployment.
- No existing live-data migration.
- No legacy API compatibility layer.
- One staging deployment and recovery rehearsal.
- Reuse of the existing application foundation.
- Internal MCP work included in the architecture baseline.

The estimates exclude:

- Legal fees and legal review lead time.
- Full production infrastructure as code.
- External app-store review time.
- Recurring operations.
- Business recruitment.
- Unapproved future product features.
- Live-data import and compatibility work.

The complete product scope assessment must be reviewed before these estimates are formally accepted.

## 22. Risks and Mitigation

| Risk ID | Risk | Severity | Mitigation |
|---|---|---|---|
| R-001 | Unauthorized business modification | Critical | Backend authentication and ownership checks |
| R-002 | Public exposure of unpublished data | Critical | Shared REST and MCP visibility policy |
| R-003 | Cross-owner data access | Critical | Scoped queries and authorization tests |
| R-004 | Lost concurrent updates | High | Optimistic locking |
| R-005 | Database migration failure | High | Flyway verification and backup restoration |
| R-006 | Breaking Flutter API changes | High | Coordinated contracts and regression tests |
| R-007 | Java 23 support limitations | High | Runtime support review and LTS evaluation |
| R-008 | Scope expansion | High | Approved MVP scope and change control |
| R-009 | Privacy non-compliance | High | Privacy review and deletion procedures |
| R-010 | MCP information leakage | High | Explicit public projections and scoped queries |
| R-011 | Deployment cost growth | Medium | Cost monitoring and managed service evaluation |
| R-012 | Low business adoption | High | Regional pilot and customer feedback |
| R-013 | Insufficient operational support | High | Minimum support and incident procedures |
| R-014 | Legacy client incompatibility | High | Confirm client inventory before contract changes |

## 23. Consequences

### 23.1 Positive Consequences

- Durable business data.
- Stronger platform security.
- Clear business ownership.
- Consistent public discovery.
- Improved relational data integrity.
- Better search scalability.
- Support for geographic expansion.
- Maintainable architecture.
- Reduced production data-loss risk.
- Foundation for future monetization.

### 23.2 Negative Consequences

- Significant changes to existing backend and Flutter code.
- Breaking changes to existing prototype API contracts.
- Additional database and infrastructure costs.
- Increased regression testing requirements.
- Additional moderation and operational responsibilities.
- Longer implementation timeline.
- Increased documentation and deployment complexity.

### 23.3 Trade-offs

The proposed architecture accepts additional initial engineering effort to establish a secure and maintainable commercial foundation.

However, unnecessary distributed infrastructure, advanced AI capabilities and monetization functionality are deferred until justified by product adoption.

## 24. Acceptance Criteria

ADR-002 may be marked Accepted when:

- [ ] Product vision and target customers are confirmed.
- [ ] Initial geographic market is approved.
- [ ] Commercial MVP scope is approved.
- [ ] Deferred features are documented.
- [ ] Guest browsing policy is approved.
- [ ] User identity and owner onboarding are approved.
- [ ] Authorization matrix is approved.
- [ ] Category hierarchy behavior is approved.
- [ ] Location and primary-location rules are approved.
- [ ] Business moderation lifecycle is approved.
- [ ] Material-edit and resubmission policies are approved.
- [ ] Soft deletion and retention policies are approved.
- [ ] Database entity scope is approved.
- [ ] REST and MCP visibility rules are approved.
- [ ] Web and mobile release strategy is approved.
- [ ] Privacy and operational requirements are identified.
- [ ] Live-data and legacy-client assumptions are verified.
- [ ] Effort estimates and exclusions are reviewed.
- [ ] Product owner approval is recorded.
- [ ] ADR-002 is committed to version control.

## 25. Outstanding Decisions

| Decision ID | Decision Required | Proposed Default | Status |
|---|---|---|---|
| OD-001 | Initial launch geography | Metro Vancouver | Pending |
| OD-002 | Launch platform | Web first | Pending |
| OD-003 | Anonymous browsing | Enabled | Pending |
| OD-004 | Owner onboarding | Self-service registration with controlled listing approval | Pending |
| OD-005 | Parent category filtering | Include descendants | Pending |
| OD-006 | Primary location | Exactly one when locations exist | Pending |
| OD-007 | Home-based business address | Optional public street address | Pending |
| OD-008 | Material-edit fields | Explicit approved field list | Pending |
| OD-009 | Published listing during reapproval | Temporarily hide listing | Pending |
| OD-010 | Rejected listing resubmission | Allowed | Pending |
| OD-011 | Business images | Confirm minimum launch scope | Pending |
| OD-012 | Operating hours | Confirm minimum launch scope | Pending |
| OD-013 | Administrator interface | Minimum usable moderation workflow | Pending |
| OD-014 | Data retention | Policy-driven retention and purge | Pending |
| OD-015 | Account deletion | Defined and tested deletion process | Pending |
| OD-016 | Existing production data | Assume none until verified | Pending |
| OD-017 | Legacy clients | Coordinated breaking release if none exist | Pending |
| OD-018 | Production backend hosting | AWS managed hosting evaluation | Pending |
| OD-019 | Java production support | Review Java 23 support and LTS alternatives | Pending |
| OD-020 | Public MCP exposure | Controlled internal access initially | Pending |
| OD-021 | Business subscription timing | After initial market validation | Pending |
| OD-022 | Commercial launch budget | Review complete scope assessment | Pending |

Outstanding decisions that affect schema, authorization or API contracts must be resolved before implementing the corresponding features.

## 26. References

| Reference | Repository-relative path | Verification |
|---|---|---|
| REF-001 | docs/architecture/ADR-001-DatabaseTechnologySelection.md | Verified |
| REF-002 | docs/architecture/SBC-101.3-ArchitectureImpactAssessment.md | Verified |
| REF-003 | docs/architecture/SBC-101.3-ProductScopeAlignmentAssessment.md | Verified in the working tree (untracked) |
| REF-004 | docs/product/01-Product-Vision.md, docs/product/02-MVP-Scope.md | Verified |
| REF-005 | docs/product/03-Product-Requirements.docx | Verified |
| REF-006 | docs/mvp-v1/ | Verified |
| REF-007 | docs/testing/08-Testing-Strategy.md | Verified |
| REF-008 | sbc-backend/src/test/RepositoryRegressionBaseline.md | Verified |
| REF-009 | docs/features/SBC-101-Persistent-Database/SBC-101.1 Repository Regression Baseline.docx | Verified |

## 27. Approval and Revision History

### 27.1 Approval

| Role | Approval Status | Date |
|---|---|---|
| Product Owner | Pending | — |
| Technical Lead | Pending | — |
| Security Review | Pending | — |

### 27.2 Revision History

| Version | Date | Description | Status |
|---|---|---|---|
| 1.0 | November 30, 2026 | Initial proposed product architecture decisions | Proposed |

---

**Decision Summary**

Sahyadri BConnect shall pursue a secure, persistent, scalable and commercially viable business directory architecture using Spring Boot, PostgreSQL, AWS Cognito and Flutter.

The proposed launch strategy prioritizes regional web deployment, trusted business discovery, owner management, moderation, privacy and operational readiness.

Native store publication, advanced AI and monetization shall be delivered incrementally according to approved product priorities.

This ADR does not authorize implementation of unapproved features. Implementation shall proceed through separately defined user stories, acceptance criteria and regression gates following product owner approval.
