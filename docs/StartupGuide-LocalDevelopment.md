Local application startup
Sahyadri BConnect | Spring Boot + Flutter + Ollama
Start Ollama, then the backend, then the frontend. Keep each service running in its own terminal.
1. Start Ollama — Terminal 1
   On your Mac, start the local AI server. Skip the serve command if Ollama is already running.
   ollama serve
   In another terminal, verify the model and server:
   ollama list
   curl http://localhost:11434/api/tags
   If llama3.2 is missing, download it once:
   ollama pull llama3.2
2. Start Spring Boot — Terminal 2
   Open the cloned SahyadriBConnect repository in IntelliJ. From its root directory:
   cd sbc-backend
   java -version
   ./mvnw spring-boot:run
   Previous configuration: JDK 23, Java 21 compilation target. If needed, import sbc-backend/pom.xml as a Maven project.
   For a full build and test run, use ./mvnw clean install. If the wrapper is unavailable, use mvn spring-boot:run with Maven installed.
   Expected result: Tomcat starts on port 8080. Backend: http://localhost:8080.
3. Locate the Flutter project — Terminal 3
   From the repository root, locate the directory containing pubspec.yaml:
   find . -name pubspec.yaml
   Change into that directory. The exact frontend folder name after repository reorganization has not been confirmed.
   flutter pub get
   flutter devices

Run and verify the frontend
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




## Local PostgreSQL Database Setup

### Configuration

| Parameter | Value |
|---|---|
| Database engine | PostgreSQL 17 |
| Verified version | 17.12 |
| Container | sbc-postgres |
| Host | localhost |
| Port | 5432 |
| Database | sbc_db |
| Username | sbc_user |
| Password | Configured in .env |
| Storage | Persistent Docker volume |

### Start PostgreSQL

From the repository root:

1. Start Docker Desktop.
2. Copy `.env.example` to `.env` if it does not already exist.
3. Configure the local database password.
4. Run `docker compose up -d --wait postgres`.
5. Run `docker compose ps` to verify container health.

### Connect to PostgreSQL

`docker compose exec postgres psql -U sbc_user -d sbc_db`

### Stop PostgreSQL

`docker compose stop postgres`

### Verification

- PostgreSQL installation and startup: PASSED
- Container health check: PASSED
- Database connectivity: PASSED
- TCP login: PASSED
- Data persistence after container recreation: PASSED
- Verification table cleanup: PASSED

Database records are retained in the persistent Docker volume.

Never commit `.env` to GitHub. Do not use `docker compose down -v` unless intentionally deleting local database data.



