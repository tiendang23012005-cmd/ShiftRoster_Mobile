@echo off
cd /d "%~dp0mobile"
call flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5080/api
pause
