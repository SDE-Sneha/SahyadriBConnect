# SBC-101.1 testing strategy

Use the [test inventory](test-cases.md) to locate executable suites and the [regression report](testing-coverage-report.md) to compare results across runs. The [baseline document](../features/SBC-101-Persistent-Database/SBC-101.1%20Repository%20Regression%20Baseline.docx) records production release blockers and migration risks.

Reuse `BusinessRepositoryContract` with an isolated PostgreSQL fixture in SBC-101.9. Verify schema migration, durability across restart, seeded data and concurrent writes separately from the repository contract. Preserve the in-memory baseline for comparison.

Chrome exercises live Cognito and the local REST backend. Keep write checks scoped to uniquely named temporary records and verify cleanup and preservation of B001–B005. The manual authentication record includes a restart observation. Session persistence across the supported lifecycle and environments remains deferred.

## Deferred verification

| Task | Deferred until |
| --- | --- |
| PostgreSQL repository integration tests | SBC-101.9 |
| Database persistence and migration verification | SBC-101.9 |
| Remaining MCP tool verification | SBC-101.10 |
| Android integration testing | SBC-101.10 |
| Flutter MCP integration testing | Future testing enhancement or before public MCP release |
| Session persistence testing | Authentication feature or MVP release |
| Python automated smoke testing | Future testing enhancement |
| Unified automated test runner | Future testing enhancement |
| Production security testing | Security feature and MVP release |
| Ollama smoke testing | Not applicable to current branch |

Production security verification must cover token validation, anonymous access, owner and non-owner access, administrator moderation, approved-only public reads and safe error responses. The REST smoke and Chrome CRUD results establish local functionality. MCP initialization establishes the handshake. Tool behavior and browser session handling require separate verification.
