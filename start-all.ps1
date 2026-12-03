# ====================================================
# Convention Hall Booking System - PowerShell Launcher
# ====================================================

$mvnDir = "C:\Users\udayk\.m2\wrapper\dists\apache-maven-3.9.6-bin\439sdfsg2nbdob9ciift5h5nse\apache-maven-3.9.6\bin"
$env:PATH = "$mvnDir;$env:PATH"

# Set your TiDB Cloud credentials:
$env:DB_HOST = "gateway01.ap-northeast-1.prod.aws.tidbcloud.com"
$env:DB_PORT = "4000"
$env:DB_USERNAME = "3Mb2d7to6uxPGUg.root"
$env:DB_PASSWORD = "qiRSjVI56jP7TCvA"
$env:DB_SSL = "true"

Write-Host "===================================================" -ForegroundColor Cyan
Write-Host "Starting Convention Hall Booking System (Local Services + RabbitMQ Docker)" -ForegroundColor Green
Write-Host "DB Host: $($env:DB_HOST)" -ForegroundColor Gray
Write-Host "DB User: $($env:DB_USERNAME)" -ForegroundColor Gray
Write-Host "===================================================" -ForegroundColor Cyan

$env:RABBITMQ_HOST = "localhost"
$env:RABBITMQ_PORT = "5672"
$env:RABBITMQ_USERNAME = "convention"
$env:RABBITMQ_PASSWORD = "convention_dev"

Write-Host "[1/6] Starting RabbitMQ event broker..." -ForegroundColor Yellow
docker compose up -d rabbitmq
if ($LASTEXITCODE -ne 0) {
    throw "Failed to start RabbitMQ. Ensure Docker Desktop is running."
}
Start-Sleep -Seconds 8

Write-Host "[2/6] Starting Eureka Discovery Server (:8761)..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd 'D:\MINE_CORE\Projects\MICRO_SRC'; mvn -pl discovery-server spring-boot:run"

Write-Host "Waiting 12 seconds for Eureka..." -ForegroundColor Gray
Start-Sleep -Seconds 12

Write-Host "[3/6] Starting API Gateway (:8080)..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd 'D:\MINE_CORE\Projects\MICRO_SRC'; mvn -pl api-gateway spring-boot:run"

Write-Host "[4/6] Starting User Service (:8081)..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd 'D:\MINE_CORE\Projects\MICRO_SRC'; mvn -pl user-service spring-boot:run"

Write-Host "[5/6] Starting Hall Service (:8082)..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd 'D:\MINE_CORE\Projects\MICRO_SRC'; mvn -pl hall-service spring-boot:run"

Write-Host "[6/6] Starting Booking Service (:8083)..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd 'D:\MINE_CORE\Projects\MICRO_SRC'; mvn -pl booking-service spring-boot:run"

Write-Host "`nAll 5 backend services launched in separate windows!" -ForegroundColor Green
Write-Host "To run frontend, open a terminal and run:" -ForegroundColor Cyan
Write-Host "   cd frontend; npm install; npm run dev" -ForegroundColor White
