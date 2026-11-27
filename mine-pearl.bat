@echo off
setlocal
cd /d "%~dp0"

echo.
echo Starting Pearl Easy Miner...
echo This window will show what the miner is doing.
echo Press Ctrl+C anytime to stop.
echo.

REM This just starts the easy Windows script in the same folder.
REM It does not install anything, and it will not start when Windows boots.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0mine-pearl.ps1"
set "ERR=%ERRORLEVEL%"

echo.
if not "%ERR%"=="0" (
  echo The miner stopped with an error.
  echo If you need help, read the README in this folder.
) else (
  echo The miner has stopped. You can close this window.
)
echo.
pause
endlocal
