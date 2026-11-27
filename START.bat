@echo off
setlocal
cd /d "%~dp0"

REM Folder that contains START.bat. %~dp0 always ends with \, so drop
REM that last character. Windows Security stores this path, wherever
REM the folder was unzipped.
set "ROOT=%~dp0"
set "ROOT=%ROOT:~0,-1%"

REM --- Let Windows Security allow this folder --------------------------
REM Crypto miners are often blocked. Only an Administrator can add a
REM folder exclusion. If this window is not Administrator, relaunch this
REM same file with the normal User Account Control prompt (ShellExecute
REM RunAs). Click Yes to allow it. If you click No, or the command is
REM blocked, we explain how to do it by hand and still start the miner.

net session >nul 2>&1
if errorlevel 1 goto NotAdmin
goto AddExclusion

:NotAdmin
echo.
echo Windows will ask you to click Yes so this folder can be allowed.
echo If you click Yes, use the new window. This window waits.
echo.
set "PEARL_BAT=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Start-Process -FilePath $env:PEARL_BAT -Verb RunAs -Wait -ErrorAction Stop; exit 0 } catch { exit 1 }"
if errorlevel 1 goto ExclusionFailed
REM The new window already added the exclusion and ran the miner.
exit /b 0

:ExclusionFailed
powershell -NoProfile -ExecutionPolicy Bypass -Command "Write-Host 'I could not add the Windows Security exclusion automatically. Add this folder by hand. Read the README section: If Windows Defender blocks it.' -ForegroundColor Yellow"
goto RunMiner

:AddExclusion
set "PEARL_ROOT=%ROOT%"
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $p = $env:PEARL_ROOT.TrimEnd('\'); $hit = $false; foreach ($e in @((Get-MpPreference -ErrorAction Stop).ExclusionPath)) { if ($e -and ($e.TrimEnd('\') -ieq $p)) { $hit = $true } }; if (-not $hit) { Add-MpPreference -ExclusionPath $p -ErrorAction Stop }; Write-Host 'Added Windows Security exclusion for this folder.' -ForegroundColor Green; exit 0 } catch { Write-Host 'I could not add the Windows Security exclusion automatically. Add this folder by hand. Read the README section: If Windows Defender blocks it.' -ForegroundColor Yellow; exit 1 }"

:RunMiner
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
