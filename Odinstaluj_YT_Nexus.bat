@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title Odinstalowywanie YT Nexus Hub v3.7.0

echo Zamykanie YT Nexus Hub...
taskkill /F /IM YT_Nexus_Hub.exe >nul 2>&1
taskkill /F /IM "YouTube NEXUS Hub.exe" >nul 2>&1
taskkill /F /FI "WINDOWTITLE eq YT Nexus Hub*" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(YT_Nexus_Hub|YouTube NEXUS Hub|AutoHotkey).*\.exe$' -and $_.CommandLine -match 'YT_Nexus_Hub|YouTube NEXUS Hub|\.nexus_core\.ahk' -and $_.ProcessId -ne $PID } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1

echo Usuwanie skrotow, plikow tymczasowych i wpisu autostartu...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$desk = [Environment]::GetFolderPath('Desktop') + '\YT Nexus Hub.lnk'; if (Test-Path -LiteralPath $desk) { Remove-Item -LiteralPath $desk -Force -ErrorAction SilentlyContinue }; " ^
    "$sm = [Environment]::GetFolderPath('Programs') + '\YT Nexus Hub'; if (Test-Path -LiteralPath $sm) { Remove-Item -LiteralPath $sm -Recurse -Force -ErrorAction SilentlyContinue }; " ^
    "$st = [Environment]::GetFolderPath('Startup') + '\YT_Nexus_Hub.lnk'; if (Test-Path -LiteralPath $st) { Remove-Item -LiteralPath $st -Force -ErrorAction SilentlyContinue }; " ^
    "Get-ChildItem -LiteralPath $env:TEMP -Directory -Filter 'YT_Nexus_Update_*' -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue; Get-ChildItem -LiteralPath $env:TEMP -File -Filter 'YT_Nexus_GH_v*' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue" >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v "YT_Nexus_Hub" /f >nul 2>&1

echo Usuwanie ustawien z rejestru...
reg delete "HKCU\Software\YT_Nexus_Hub" /f >nul 2>&1

echo Usuwanie plikow aplikacji...
set "APP_DIR=%LocalAppData%\YT Nexus Hub"
set "SELF_DIR=%~dp0"
if "%SELF_DIR:~-1%"=="\" set "SELF_DIR=%SELF_DIR:~0,-1%"

if /I "%SELF_DIR%"=="%APP_DIR%" (
    echo.
    echo [OK] YT Nexus Hub zostal odinstalowany. Folder aplikacji zostanie usuniety po zamknieciu okna.
    pause
    start "" /min cmd /c "timeout /t 1 /nobreak >nul & rmdir /S /Q "%APP_DIR%" >nul 2>&1"
    exit /b 0
) else (
    if exist "%APP_DIR%" rmdir /S /Q "%APP_DIR%" >nul 2>&1
)

echo.
echo [OK] YT Nexus Hub zostal calkowicie odinstalowany.
pause
