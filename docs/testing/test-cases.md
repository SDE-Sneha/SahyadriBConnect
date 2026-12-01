# SBC-101.1 test inventory

The [regression report](testing-coverage-report.md) records results. Executable test files contain the detailed assertions and checkpoint definitions.

| Suite | Source | Scope |
| --- | --- | --- |
| Backend Maven | [JUnit suites](../../sbc-backend/src/test/java/com/sbc), [backend baseline notes](../../sbc-backend/src/test/RepositoryRegressionBaseline.md) | Repository contract and in-memory behavior, service mapping and status transitions, controller delegation, and MockMvc CRUD, validation and error responses. |
| Flutter widget | [Widget suites](../../sbc-frontend/test/screens) | Splash and login, HomeScreen state, navigation and logout, and individual HomeScreen widgets. Uses test doubles where applicable. |
| Chrome authentication | [Entry point](../../sbc-frontend/integration_test/auth_web_test.dart), [INT-AUTH-001–009](../../sbc-frontend/integration_test/auth/auth_flow_test.dart) | Cognito authentication and Flutter navigation and logout. |
| Chrome HomeScreen | [Entry point](../../sbc-frontend/integration_test/home_web_test.dart), [INT-HOME-001–014](../../sbc-frontend/integration_test/home/home_screen_flow_test.dart) | Live backend data, approved display and pending exclusion in Flutter, HomeScreen navigation and logout. |
| Chrome business list | [Entry point](../../sbc-frontend/integration_test/business_list_web_test.dart), [INT-BLS-001–023](../../sbc-frontend/integration_test/business/business_list_flow_test.dart) | Explore search and filters, including Flutter-side category and city filtering, empty results, detail navigation and logout. |
| Chrome business CRUD | [Entry point](../../sbc-frontend/integration_test/business_crud_web_test.dart), [INT-CRUD-001–026](../../sbc-frontend/integration_test/business/business_crud_flow_test.dart), [REST and cleanup helper](../../sbc-frontend/integration_test/helpers/business_test_helper.dart) | Flutter UI creation, REST read/update/delete, original ID and PENDING status preserved on update, 404 after deletion, and baseline data checks and cleanup. Owner-specific UI and authorization remain unverified. |
| Manual authentication | [MT-LGN-001–014](manual/FlutterSmokeTests.docx) | Manual launch, Cognito login, validation, navigation, logout and restart observation. Broader session persistence remains deferred. |
