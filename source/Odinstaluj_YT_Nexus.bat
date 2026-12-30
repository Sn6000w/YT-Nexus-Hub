@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title Odinstalowywanie YT Nexus Hub v4.3.5

echo Zamykanie YT Nexus Hub...
taskkill /F /IM YT_Nexus_Hub.exe >nul 2>&1
taskkill /F /IM "YouTube NEXUS Hub.exe" >nul 2>&1

echo Usuwanie skrotow i wpisow autostartu...
set "REAL_DESKTOP="
for /f "tokens=2*" %%A in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" /v "Desktop" 2^>nul') do (
    if /I "%%A"=="REG_EXPAND_SZ" set "REAL_DESKTOP=%%B"
    if /I "%%A"=="REG_SZ" set "REAL_DESKTOP=%%B"
)
if defined REAL_DESKTOP set "REAL_DESKTOP=%REAL_DESKTOP:"=%"
if defined REAL_DESKTOP call set "REAL_DESKTOP=%REAL_DESKTOP%"
if defined REAL_DESKTOP if exist "%REAL_DESKTOP%\YT Nexus Hub.lnk" del /F /Q "%REAL_DESKTOP%\YT Nexus Hub.lnk" >nul 2>&1
if exist "%USERPROFILE%\Desktop\YT Nexus Hub.lnk" del /F /Q "%USERPROFILE%\Desktop\YT Nexus Hub.lnk" >nul 2>&1
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\YT_Nexus_Hub.lnk" del /F /Q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\YT_Nexus_Hub.lnk" >nul 2>&1
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\YT Nexus Hub" rmdir /S /Q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\YT Nexus Hub" >nul 2>&1

for /d %%T in ("%TEMP%\YT_Nexus_Update_*") do rmdir /S /Q "%%~T" >nul 2>&1
del /F /Q "%TEMP%\YT_Nexus_GH_v*" >nul 2>&1
del /F /Q "%TEMP%\YT_Nexus_Apply_*.bat" >nul 2>&1
del /F /Q "%TEMP%\YT_Nexus_ZipList_*.txt" >nul 2>&1
del /F /Q "%TEMP%\YT_Nexus_Build.exe" >nul 2>&1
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
    cd /d "%TEMP%"
    start "" /min cmd /c "timeout /t 1 /nobreak >nul & rmdir /S /Q "%APP_DIR%" >nul 2>&1"
    exit /b 0
) else (
    if exist "%APP_DIR%" rmdir /S /Q "%APP_DIR%" >nul 2>&1
)

echo.
echo [OK] YT Nexus Hub zostal calkowicie odinstalowany.
pause
