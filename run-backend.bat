@echo off
cd /d "%~dp0backend"
set ASPNETCORE_ENVIRONMENT=Development
dotnet run --project HRShift.Api --urls http://localhost:5080
pause
