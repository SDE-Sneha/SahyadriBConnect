# Local application startup

## PostgreSQL and Spring Boot

1. Start Docker Desktop and use JDK 23.
2. If the root `.env` is missing, copy `.env.example` to `.env`. Set `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_PORT` for your local database. Use shell-compatible assignments and single-quote passwords with special characters. Keep `.env` out of Git.
3. From the repository root, start PostgreSQL with `docker compose up -d --wait postgres`. For an existing volume, `.env` must match the database and role already initialized in PostgreSQL.
4. Run `./sbc-backend/start-local.sh` from the repository root, or invoke the script by its path from any directory. It loads the root `.env`, selects the `local` profile, and honors any exported `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME` and `SPRING_DATASOURCE_PASSWORD` overrides. The backend listens on port 8080.

## Automated backend tests

With Docker running, execute `./mvnw clean verify` from `sbc-backend`. The integration tests start their own PostgreSQL 17 container. Local database credentials are unnecessary.

## Production profile

Set `SPRING_PROFILES_ACTIVE=prod` and supply `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME` and `SPRING_DATASOURCE_PASSWORD` through the deployment environment before starting the packaged application.

## Run and verify the frontend

For local AI functionality, start `ollama serve` in a separate terminal. Run `ollama pull llama3.2` if the model is missing. For the frontend, run `flutter pub get` from `sbc-frontend` before selecting a device.

4. Choose a Flutter device
   Android: start Pixel_10_Pro in Android Studio or IntelliJ Device Manager. Use the device ID shown by flutter devices.
   flutter run -d emulator-5554
   For Chrome or macOS, use one of the following instead:
   flutter run -d chrome
   flutter run -d macos
   For iOS, run open -a Simulator, then flutter devices and flutter run -d with the actual simulator ID.
5. Check backend connectivity
   Check lib/services/api_client.dart and use the correct base URL for the selected platform.
   Platform	Backend base URL
   Android emulator	http://10.0.2.2:8080
   Chrome / macOS / iOS simulator	http://localhost:8080
6. Verify application functionality
   Sign in using AWS Cognito. Protected API endpoints require a valid token. Check the business directory, profile and AI search.
   /api/businesses
   /api/businesses?city=Surrey
   /api/users/me
   /api/businesses/my
   /api/ai/chat
   /mcp
   These are endpoint paths, not all browser GET requests; use the appropriate HTTP method and authentication.
   Daily startup checklist
   ☐  Ollama running on port 11434
   ☐  Spring Boot running on port 8080
   ☐  Flutter device and app running
   ☐  Cognito login, business directory and AI search working
   To stop foreground services, press Ctrl+C in their respective terminals.
