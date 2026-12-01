
# ADR-001 — Database Technology Selection

| Attribute | Details |
|---|---|
| Project | Sahyadri BConnect |
| Feature | SBC-101 — Persistent Database |
| User Story | SBC-101.2 — Finalize Database Technology |
| Date | November 30, 2026 |
| Status | Proposed — pending final review |
| Decision | PostgreSQL 17 |

## 1. Context

Sahyadri BConnect currently uses an in-memory repository for business data. Data must be persisted across application restarts to support MVP deployment and future business growth.

The persistence solution must preserve existing REST API behaviour, business approval workflows, repository contracts, authentication integration and MCP functionality.

## 2. Alternatives Considered

- PostgreSQL
- MySQL
- Amazon DynamoDB
- MongoDB

## 3. Decision

PostgreSQL 17 is selected as the proposed relational database for Sahyadri BConnect.

The application will use Spring Data JPA, Hibernate ORM, Flyway and HikariCP.

The existing IBusinessRepository interface will be retained, and a new PostgreSQL-backed implementation will be introduced.

## 4. Decision Rationale

- Relational data modelling
- ACID transaction support
- Flexible search and indexing capabilities
- Spring Boot integration
- Open-source database engine
- Docker-based local development
- Managed cloud hosting availability
- Support for future geographical search
- Support for future subscriptions, memberships and business relationships

## 5. Technology Stack

| Component | Version |
|---|---|
| Java | 23 |
| Spring Boot | 4.1.1 |
| Spring AI | 2.0.1 |
| Maven | 3.10.2 |
| PostgreSQL Server | 17 |
| PostgreSQL JDBC Driver | 42.7.13 |
| Spring Data JPA Starter | 4.1.1 |
| Spring Data BOM | 2026.0.1 |
| Hibernate ORM | 7.4.5.Final |
| Flyway | 12.4.0 |
| HikariCP | 7.0.2 |
| Testcontainers | 2.0.5 |
| Docker | 28.1.1 |
| Docker Compose | 2.36.0 |

Dependency versions will be managed by Spring Boot wherever possible.

## 6. Environment Strategy

| Environment | Persistence |
|---|---|
| Unit testing | In-memory repository |
| Local development | Docker PostgreSQL |
| Integration testing | Testcontainers PostgreSQL |
| CI/CD | Testcontainers PostgreSQL |
| Production | Managed PostgreSQL |

## 7. Migration Strategy

Flyway will manage version-controlled database migrations.

Hibernate will validate the database schema in persistent environments rather than automatically modifying it.

Existing repository behaviour must be preserved.

## 8. Testing Strategy

- Reuse the existing repository contract tests.
- Execute integration tests against real PostgreSQL.
- Verify persistence across application restarts.
- Verify case-insensitive search behaviour.
- Verify nullable fields and significant whitespace.
- Verify same-record concurrency behaviour.
- Verify existing REST API functionality.
- Verify Flutter, MCP and AI integrations.

## 9. Security Strategy

- Externalize database credentials.
- Exclude secrets from source control.
- Restrict production database network access.
- Use encrypted production database connections.
- Configure appropriate database user permissions.
- Establish production backup and recovery procedures.

## 10. Risks and Mitigation

| Risk | Mitigation |
|---|---|
| Repository behaviour changes | Reuse repository contract tests |
| Database schema drift | Flyway and Hibernate validation |
| Dependency conflicts | Spring Boot dependency management |
| Database credentials exposure | Environment variables and secret management |
| Data loss | Persistent volumes and production backups |
| Concurrent updates | Transaction management and concurrency tests |
| Java 23 non-LTS lifecycle | Review supported LTS migration before production |

## 11. Production Hosting

AWS RDS PostgreSQL is a proposed production hosting option.

The final hosting provider, instance size, backup configuration and monthly budget will be determined before production deployment.

## 12. Verification Status

- Development environment verified.
- Docker availability verified.
- PostgreSQL default port availability verified.
- Java 23 project configuration verified.
- Existing database dependencies reviewed.
- Spring Boot managed dependency versions verified.
- Existing application configuration reviewed.
- Runtime database compatibility pending implementation.
- Java 23 regression test results pending confirmation.

## 13. Next Steps

Proceed to SBC-101.3 — Design database schema and indexes after reviewing and accepting this decision.
