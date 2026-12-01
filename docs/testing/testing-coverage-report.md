# SBC-101.1 regression results

Branch `sbc-101-persistent-database`. This report aggregates the latest recorded results across separate runs. The backend count comes from the November 27, 2026 Maven baseline. This documentation update reviewed the supplied results and repository evidence without rerunning the suites.

| Automated suite | Executable tests passed | Chrome checkpoints passed |
| --- | ---: | ---: |
| Backend Maven baseline | 121 | |
| Flutter widget tests | 151 | |
| Chrome authentication integration | 1 | 9 |
| Chrome HomeScreen integration | 1 | 14 |
| Chrome business list integration | 1 | 23 |
| Chrome business CRUD integration | 1 | 26 |
| **Total** | **276** | **72 across 4 Chrome tests** |

Each Chrome flow registers one executable test. Its checkpoints describe steps within that test. CRUD creates the business through Flutter UI and performs read, update and delete through REST. Owner-specific UI and authorization remain unverified. See the [test inventory](test-cases.md) for source files and scope.

| Other verification | Recorded result |
| --- | --- |
| Manual Flutter authentication | 14 passed in the [manual smoke record](manual/FlutterSmokeTests.docx) |
| Flutter analyzer | No issues found |
| REST API smoke testing | Passed for the recorded smoke scope |
| MCP initialization | HTTP 200 with a session ID. Negotiated protocol `2025-06-18`. |
| Baseline business data integrity | B001–B005 preserved |
| Temporary CRUD records | Successfully removed |
| Git diff validation | Passed |

## Flutter line coverage

The [latest LCOV snapshot](coverage/SBC-101.1-step-4.15.info) records **37.06% overall** (839 of 2,264 instrumented lines) and **100% for `home_screen.dart`** (97 of 97). The HomeScreen figure applies to that file. No backend coverage percentage was recorded.

| Snapshot | Overall line coverage | HomeScreen lines hit |
| --- | ---: | ---: |
| [Initial baseline](coverage/SBC-101.1-flutter-baseline.info) | 6.01% | 1/86 |
| [Step 4.11](coverage/SBC-101.1-step-4.11.info) | 13.22% | 1/86 |
| [Step 4.13](coverage/SBC-101.1-step-4.13.info) | 13.79% | 1/86 |
| [Step 4.14.6](coverage/SBC-101.1-step-4.14.6.info) | 14.77% | 24/90 |
| [Step 4.14.7](coverage/SBC-101.1-step-4.14.7.info) | 35.78% | 68/97 |
| [Step 4.14.8](coverage/SBC-101.1-step-4.14.8.info) | 37.06% | 97/97 |
| [Step 4.15](coverage/SBC-101.1-step-4.15.info) | 37.06% | 97/97 |

See the [testing strategy](08-Testing-Strategy.md) for deferred verification and the [SBC-101.1 baseline](../features/SBC-101-Persistent-Database/SBC-101.1%20Repository%20Regression%20Baseline.docx) for findings and migration risks.
