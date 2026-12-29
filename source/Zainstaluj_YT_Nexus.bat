@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title Instalator YT Nexus Hub v3.10.5

set "APP_DIR=%LocalAppData%\YT Nexus Hub"
set "SRC_EXE=%~dp0build\YT_Nexus_Hub.exe"
set "SRC_AHK=%~dp0YouTube NEXUS Hub - YT Random TIME v3.10.5.ahk"
set "SRC_ICO=%~dp0yt_nexus.ico"
set "CEL_EXE=%APP_DIR%\YT_Nexus_Hub.exe"
set "CEL_CORE=%APP_DIR%\.nexus_core.ahk"
set "CEL_AHK=%APP_DIR%\YT_Nexus_Hub.ahk"
set "ICO_FILE=%APP_DIR%\yt_nexus.ico"
set "UPDATE_DIR=%USERPROFILE%\Downloads\YT Nexus Updates"
set "REG_KEY=HKCU\Software\YT_Nexus_Hub"

for /f "tokens=2*" %%A in ('reg query "%REG_KEY%" /v "FolderAktualizacji" 2^>nul') do (
    if /I "%%A"=="REG_SZ" if not "%%B"=="" set "UPDATE_DIR=%%B"
)

echo ============================================================
echo   Instalator YT Nexus Hub v3.10.5
echo ============================================================
echo.

if not exist "%APP_DIR%" mkdir "%APP_DIR%"
if not exist "%UPDATE_DIR%" mkdir "%UPDATE_DIR%" >nul 2>&1
reg add "%REG_KEY%" /v "FolderAktualizacji" /t REG_SZ /d "%UPDATE_DIR%" /f >nul 2>&1

echo Zamykanie poprzedniej instancji ^(jesli dziala^)...
taskkill /F /IM YT_Nexus_Hub.exe >nul 2>&1
taskkill /F /IM "YouTube NEXUS Hub.exe" >nul 2>&1
timeout /t 1 /nobreak >nul

if exist "%SRC_ICO%" copy /Y "%SRC_ICO%" "%ICO_FILE%" >nul 2>&1

set "AHK_REG_DIR="
for %%R in ("HKLM\SOFTWARE\AutoHotkey" "HKCU\SOFTWARE\AutoHotkey") do (
    if not defined AHK_REG_DIR (
        for /f "tokens=2*" %%A in ('reg query %%~R /v "InstallDir" 2^>nul') do (
            if /I "%%A"=="REG_SZ" if not "%%B"=="" set "AHK_REG_DIR=%%B"
        )
    )
)
if defined AHK_REG_DIR if "%AHK_REG_DIR:~-1%"=="\" set "AHK_REG_DIR=%AHK_REG_DIR:~0,-1%"

set "AHK64="
for %%B in (
    "%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe"
    "%LocalAppData%\Programs\AutoHotkey\v2\AutoHotkey64.exe"
    "%ProgramFiles(x86)%\AutoHotkey\v2\AutoHotkey64.exe"
    "%AHK_REG_DIR%\v2\AutoHotkey64.exe"
    "%AHK_REG_DIR%\AutoHotkey64.exe"
) do (
    if not defined AHK64 if exist "%%~B" set "AHK64=%%~B"
)

set "AHK2EXE="
for %%P in (
    "%ProgramFiles%\AutoHotkey\Compiler\Ahk2Exe.exe"
    "%ProgramFiles(x86)%\AutoHotkey\Compiler\Ahk2Exe.exe"
    "%LocalAppData%\Programs\AutoHotkey\Compiler\Ahk2Exe.exe"
    "%AHK_REG_DIR%\Compiler\Ahk2Exe.exe"
) do (
    if not defined AHK2EXE if exist "%%~P" set "AHK2EXE=%%~P"
)

set "MODE="

if exist "%SRC_EXE%" (
    copy /Y "%SRC_EXE%" "%CEL_EXE%" >nul
    if not errorlevel 1 (
        if exist "%CEL_CORE%" attrib -h -s "%CEL_CORE%" >nul 2>&1
        if exist "%CEL_CORE%" del /F /Q "%CEL_CORE%" >nul 2>&1
        if exist "%CEL_AHK%" del /F /Q "%CEL_AHK%" >nul 2>&1
        set "MODE=EXE"
    )
)

if not defined MODE if defined AHK2EXE if exist "%SRC_AHK%" (
    if exist "%TEMP%\YT_Nexus_Build.exe" del /F /Q "%TEMP%\YT_Nexus_Build.exe" >nul 2>&1
    if defined AHK64 (
        if exist "%ICO_FILE%" (
            "%AHK2EXE%" /in "%SRC_AHK%" /out "%TEMP%\YT_Nexus_Build.exe" /base "%AHK64%" /icon "%ICO_FILE%"
        ) else (
            "%AHK2EXE%" /in "%SRC_AHK%" /out "%TEMP%\YT_Nexus_Build.exe" /base "%AHK64%"
        )
    ) else (
        if exist "%ICO_FILE%" (
            "%AHK2EXE%" /in "%SRC_AHK%" /out "%TEMP%\YT_Nexus_Build.exe" /icon "%ICO_FILE%"
        ) else (
            "%AHK2EXE%" /in "%SRC_AHK%" /out "%TEMP%\YT_Nexus_Build.exe"
        )
    )
    if not errorlevel 1 if exist "%TEMP%\YT_Nexus_Build.exe" (
        move /Y "%TEMP%\YT_Nexus_Build.exe" "%CEL_EXE%" >nul
        if exist "%CEL_CORE%" attrib -h -s "%CEL_CORE%" >nul 2>&1
        if exist "%CEL_CORE%" del /F /Q "%CEL_CORE%" >nul 2>&1
        if exist "%CEL_AHK%" del /F /Q "%CEL_AHK%" >nul 2>&1
        set "MODE=EXE"
    ) else (
        if exist "%TEMP%\YT_Nexus_Build.exe" del /F /Q "%TEMP%\YT_Nexus_Build.exe" >nul 2>&1
    )
)

if not defined MODE if exist "%CEL_EXE%" if exist "%SRC_AHK%" (
    if exist "%CEL_CORE%" attrib -h -s "%CEL_CORE%" >nul 2>&1
    copy /Y "%SRC_AHK%" "%CEL_CORE%" >nul
    if exist "%CEL_AHK%" del /F /Q "%CEL_AHK%" >nul 2>&1
    set "MODE=HOST_SCRIPT"
)

if not defined MODE if defined AHK64 if exist "%SRC_AHK%" (
    copy /Y "%SRC_AHK%" "%CEL_AHK%" >nul
    if exist "%CEL_CORE%" attrib -h -s "%CEL_CORE%" >nul 2>&1
    if exist "%CEL_CORE%" del /F /Q "%CEL_CORE%" >nul 2>&1
    set "MODE=AHK_V2"
)

if not defined MODE (
    echo [BLAD] Nie znaleziono AutoHotkey v2 ani gotowego pliku YT_Nexus_Hub.exe.
    echo Zainstaluj AutoHotkey v2 z https://www.autohotkey.com/ i uruchom ponownie.
    pause
    exit /b 1
)

echo [OK] Tryb instalacji: %MODE%
echo [OK] Zainstalowano YT Nexus Hub v3.10.5 w:
echo      %APP_DIR%
echo [INFO] Uruchamiam aplikacje i odswiezam skroty...

if "%MODE%"=="HOST_SCRIPT" (
    start "" "%CEL_EXE%" /script "%CEL_CORE%" /install
) else if "%MODE%"=="AHK_V2" (
    start "" "%AHK64%" "%CEL_AHK%" /install
) else (
    start "" "%CEL_EXE%" /install
)

timeout /t 2 >nul
exit /b 0
