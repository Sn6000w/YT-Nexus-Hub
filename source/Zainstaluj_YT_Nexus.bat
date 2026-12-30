@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title YT Nexus Hub v4.4.0 - Launcher

set "SRC_AHK=%~dp0YouTube NEXUS Hub - YT Random TIME v4.4.0.ahk"
set "SRC_EXE=%~dp0build\YT_Nexus_Hub.exe"

echo ============================================================
echo   YT Nexus Hub v4.4.0
echo ============================================================
echo.

if exist "%SRC_EXE%" (
    echo [OK] Uruchamiam gotowy plik YT_Nexus_Hub.exe...
    start "" "%SRC_EXE%" /install
    exit /b 0
)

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

if defined AHK64 if exist "%SRC_AHK%" (
    echo [OK] Uruchamiam w podpisanym srodowisku AutoHotkey v2...
    start "" "%AHK64%" "%SRC_AHK%" /install
    exit /b 0
)

echo [INFO] Nie znaleziono AutoHotkey v2 ani pliku build\YT_Nexus_Hub.exe.
echo.
echo Aby uruchomic YT Nexus Hub bez ostrzezen od niepodpisanych plikow:
echo   1. Zainstaluj bezplatny AutoHotkey v2 ze strony https://www.autohotkey.com/
echo   2. Kliknij dwukrotnie plik:
echo      YouTube NEXUS Hub - YT Random TIME v4.4.0.ahk
echo      ^(nie musisz wtedy uruchamiac zadnego pliku .bat!^)
echo.
pause
exit /b 1
