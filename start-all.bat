@echo off
setlocal

set "PROJECT_DIR=%~dp0"
pushd "%PROJECT_DIR%" >nul 2>&1
if errorlevel 1 (
    echo ERROR: Could not open the project directory: "%PROJECT_DIR%"
    pause
    exit /b 1
)

if not exist "pom.xml" (
    echo ERROR: pom.xml was not found in "%PROJECT_DIR%".
    goto :fail
)
if not exist "docker-compose.yml" (
    echo ERROR: docker-compose.yml was not found in "%PROJECT_DIR%".
    goto :fail
)
if not exist "frontend\package.json" (
    echo ERROR: frontend\package.json was not found.
    goto :fail
)
if not exist "frontend\node_modules\.bin\vite.cmd" (
    echo ERROR: Frontend packages are missing. Run "npm install" in the frontend folder.
    goto :fail
)

where.exe docker >nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker CLI was not found. Install Docker Desktop and reopen this terminal.
    goto :fail
)
docker compose version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker Compose is unavailable. Update or reinstall Docker Desktop.
    goto :fail
)
docker info >nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker Desktop is not running or the Docker daemon is unavailable.
    goto :fail
)

for %%P in (8761 8080 8081 8082 8083 5173) do (
    netstat -ano -p tcp | findstr /R /C:":%%P .*LISTENING" >nul
    if not errorlevel 1 (
        echo ERROR: Port %%P is already in use. Close the previous service window or stop the program using it.
        goto :fail
    )
)

for /d %%J in ("%ProgramFiles%\Eclipse Adoptium\jdk-17*") do (
    if exist "%%~fJ\bin\javac.exe" set "JAVA_HOME=%%~fJ"
)
if not defined JAVA_HOME (
    echo ERROR: JAVA_HOME is not set. Install JDK 17 and configure JAVA_HOME.
    goto :fail
)
if not exist "%JAVA_HOME%\bin\javac.exe" (
    echo ERROR: JAVA_HOME does not point to a JDK. Set it to the JDK 17 folder.
    goto :fail
)
set "PATH=%JAVA_HOME%\bin;%PATH%"

where.exe java >nul 2>&1
if errorlevel 1 (
    echo ERROR: Java was not found in PATH. Install JDK 17 and configure JAVA_HOME/PATH.
    goto :fail
)
where.exe javac >nul 2>&1
if errorlevel 1 (
    echo ERROR: javac was not found. A JDK is required; a Java runtime alone is not enough.
    goto :fail
)
where.exe node >nul 2>&1
if errorlevel 1 (
    echo ERROR: Node.js was not found in PATH. Install Node.js and reopen this terminal.
    goto :fail
)
where.exe npm >nul 2>&1
if errorlevel 1 (
    echo ERROR: npm was not found in PATH. Install Node.js and reopen this terminal.
    goto :fail
)
where.exe curl.exe >nul 2>&1
if errorlevel 1 (
    echo ERROR: curl.exe was not found in PATH. Install or enable Windows curl.
    goto :fail
)
if defined MAVEN_HOME if not exist "%MAVEN_HOME%\bin\mvn.cmd" set "MAVEN_HOME="
if not defined MAVEN_HOME set "MAVEN_HOME=%LOCALAPPDATA%\Programs\Apache\Maven\apache-maven-3.10.2"
if exist "%MAVEN_HOME%\bin\mvn.cmd" set "PATH=%MAVEN_HOME%\bin;%PATH%"
where.exe mvn >nul 2>&1
if errorlevel 1 (
    echo ERROR: Maven was not found in PATH. Install Maven and reopen this terminal.
    goto :fail
)
call mvn -version
if errorlevel 1 (
    echo ERROR: Maven could not start. Check JAVA_HOME and your JDK installation.
    goto :fail
)

set "DB_HOST=localhost"
set "DB_PORT=3307"
set "DB_USERNAME=root"
set "DB_PASSWORD=root"
set "DB_SSL=false"

set "RABBITMQ_HOST=localhost"
set "RABBITMQ_PORT=5672"
set "RABBITMQ_USERNAME=convention"
set "RABBITMQ_PASSWORD=convention_dev"
set "EUREKA_SERVER_URL=http://localhost:8761/eureka/"

echo ===================================================
echo Starting Convention Hall Booking Services...
echo Database: local MySQL at %DB_HOST%:%DB_PORT%
echo ===================================================

echo [1/8] Starting local MySQL database...
echo [2/8] Starting RabbitMQ event broker...
docker compose up -d mysql rabbitmq
if errorlevel 1 (
    echo ERROR: Docker Compose could not start MySQL and RabbitMQ. Check the Docker output above.
    goto :fail
)

echo Waiting for RabbitMQ to become healthy...
for /L %%i in (1,1,30) do (
    docker exec convention-rabbitmq rabbitmq-diagnostics -q ping >nul 2>&1
    if not errorlevel 1 goto :rabbitmq_ready
    timeout /t 2 /nobreak >nul
)
echo ERROR: RabbitMQ did not become ready within 60 seconds.
goto :fail

:rabbitmq_ready
echo RabbitMQ is ready.

echo Waiting for MySQL to become healthy...
for /L %%i in (1,1,60) do (
    docker exec convention-mysql mysqladmin ping -h localhost -u root -proot >nul 2>&1
    if not errorlevel 1 goto :mysql_ready
    timeout /t 2 /nobreak >nul
)
echo ERROR: MySQL did not become ready within 120 seconds.
goto :fail

:mysql_ready
echo MySQL is ready.

echo [3/8] Starting Eureka Discovery Server (Port 8761)...
start "Discovery Server" "%ComSpec%" /k "mvn -pl discovery-server spring-boot:run"

echo Waiting 15 seconds for Eureka to initialize...
timeout /t 15 /nobreak >nul

echo [4/8] Starting API Gateway (Port 8080)...
start "API Gateway" "%ComSpec%" /k "mvn -pl api-gateway spring-boot:run"

echo [5/8] Starting User Service (Port 8081)...
start "User Service" "%ComSpec%" /k "mvn -pl user-service spring-boot:run"

echo [6/8] Starting Hall Service (Port 8082)...
start "Hall Service" "%ComSpec%" /k "mvn -pl hall-service spring-boot:run"

echo [7/8] Starting Booking Service (Port 8083)...
start "Booking Service" "%ComSpec%" /k "mvn -pl booking-service spring-boot:run"

echo Waiting for the Venue Catalog API to respond...
for /L %%i in (1,1,30) do (
    curl.exe --fail --silent --output NUL --max-time 2 "http://localhost:8080/api/halls"
    if not errorlevel 1 goto :catalog_ready
    timeout /t 2 /nobreak >nul
)
echo ERROR: Venue Catalog API did not respond within 120 seconds.
echo Check the API Gateway and Hall Service command windows for startup errors.
goto :fail

:catalog_ready
echo Venue Catalog API is responding.

echo [8/8] Starting Frontend (Vite)...
pushd "%PROJECT_DIR%frontend" >nul
start "Frontend" "%ComSpec%" /k "npm run dev"
popd

echo.
echo Local MySQL, RabbitMQ, five backend services, and frontend were launched.
echo Check each window for Maven startup errors before using the application.
echo.
echo RabbitMQ management UI: http://localhost:15672
echo Eureka dashboard:       http://localhost:8761
echo API Gateway:            http://localhost:8080
echo Frontend:                http://localhost:5173
echo ===================================================
popd
pause
exit /b 0

:fail
popd
echo.
echo Startup stopped because of the error above.
pause
exit /b 1
