@echo off
cd /d "%~dp0"
where rokit >nul 2>nul || (echo Rokit is not installed yet. See step 1 in README.md & pause & exit /b 1)
rokit install
rojo plugin install
echo.
echo Done. Restart Roblox Studio, then double-click start.bat
pause
