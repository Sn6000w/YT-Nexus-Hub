@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title YT Nexus Hub v3.10.5 - Budowanie EXE i Instalatora

set "AHK_SRC=%~dp0YouTube NEXUS Hub - YT Random TIME v3.10.5.ahk"
set "BUILD_DIR=%~dp0build"
set "OUT_EXE=%BUILD_DIR%\YT_Nexus_Hub.exe"
set "ISS_FILE=%~dp0YT_Nexus_Installer_v3.10.5.iss"

echo ============================================================
echo   YT Nexus Hub v3.10.5 - Generator EXE oraz Setup.exe
echo ============================================================
echo.

if not exist "%AHK_SRC%" (
    echo [BLAD] Brak pliku: %AHK_SRC%
    pause
    exit /b 1
)

if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"

REM 1. Szukanie Ahk2Exe.exe oraz AutoHotkey v2 (foldery + rejestr InstallDir)
set "AHK_REG_DIR="
for %%R in ("HKLM\SOFTWARE\AutoHotkey" "HKCU\SOFTWARE\AutoHotkey") do (
    if not defined AHK_REG_DIR (
        for /f "tokens=2*" %%A in ('reg query %%~R /v "InstallDir" 2^>nul') do (
            if /I "%%A"=="REG_SZ" if not "%%B"=="" set "AHK_REG_DIR=%%B"
        )
    )
)
if defined AHK_REG_DIR if "%AHK_REG_DIR:~-1%"=="\" set "AHK_REG_DIR=%AHK_REG_DIR:~0,-1%"

set "AHK2EXE="
for %%P in (
    "%ProgramFiles%\AutoHotkey\Compiler\Ahk2Exe.exe"
    "%ProgramFiles(x86)%\AutoHotkey\Compiler\Ahk2Exe.exe"
    "%LocalAppData%\Programs\AutoHotkey\Compiler\Ahk2Exe.exe"
    "%AHK_REG_DIR%\Compiler\Ahk2Exe.exe"
) do (
    if not defined AHK2EXE if exist "%%~P" set "AHK2EXE=%%~P"
)

if not defined AHK2EXE (
    echo [BLAD] Nie znaleziono Ahk2Exe.exe ^(AutoHotkey v2^).
    echo Zainstaluj AutoHotkey v2 ze strony https://www.autohotkey.com/ i uruchom ponownie.
    pause
    exit /b 1
)

set "AHK_BASE="
for %%B in (
    "%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe"
    "%LocalAppData%\Programs\AutoHotkey\v2\AutoHotkey64.exe"
    "%ProgramFiles(x86)%\AutoHotkey\v2\AutoHotkey64.exe"
    "%AHK_REG_DIR%\v2\AutoHotkey64.exe"
    "%AHK_REG_DIR%\AutoHotkey64.exe"
    "%ProgramFiles%\AutoHotkey\v2\AutoHotkey32.exe"
    "%ProgramFiles(x86)%\AutoHotkey\v2\AutoHotkey32.exe"
    "%AHK_REG_DIR%\v2\AutoHotkey32.exe"
) do (
    if not defined AHK_BASE if exist "%%~B" set "AHK_BASE=%%~B"
)

set "APP_ICO="
for %%C in (
    "%~dp0yt_nexus.ico"
    "%~dp0yt_random.ico"
    "%LocalAppData%\YT Nexus Hub\yt_nexus.ico"
    "%LocalAppData%\YT Nexus Hub\yt_random.ico"
) do (
    if not defined APP_ICO if exist "%%~C" set "APP_ICO=%%~C"
)

REM Usun stare EXE, aby blad kompilacji nie przepuscil poprzedniej wersji
if exist "%OUT_EXE%" del /F /Q "%OUT_EXE%" >nul 2>&1

echo [1/2] Kompilowanie AHK do YT_Nexus_Hub.exe...
if defined APP_ICO echo [INFO] Uzywam ikony: %APP_ICO%
if defined AHK_BASE (
    if defined APP_ICO (
        "%AHK2EXE%" /in "%AHK_SRC%" /out "%OUT_EXE%" /base "%AHK_BASE%" /icon "%APP_ICO%"
    ) else (
        "%AHK2EXE%" /in "%AHK_SRC%" /out "%OUT_EXE%" /base "%AHK_BASE%"
    )
) else (
    if defined APP_ICO (
        "%AHK2EXE%" /in "%AHK_SRC%" /out "%OUT_EXE%" /icon "%APP_ICO%"
    ) else (
        "%AHK2EXE%" /in "%AHK_SRC%" /out "%OUT_EXE%"
    )
)

if errorlevel 1 (
    echo [BLAD] Kompilator Ahk2Exe zwrocil blad.
    pause
    exit /b 1
)
if not exist "%OUT_EXE%" (
    echo [BLAD] Kompilacja do EXE nie powiodla sie ^(brak pliku wyjsciowego^).
    pause
    exit /b 1
)
echo [OK] Zbudowano: %OUT_EXE%
echo.

REM 2. Szukanie Inno Setup (ISCC.exe) do budowy YT_Nexus_Setup_v3.10.5.exe
set "ISCC="
for %%K in (
    "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Inno Setup 6_is1"
    "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Inno Setup 6_is1"
    "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Inno Setup 6_is1"
) do (
    if not defined ISCC (
        for /f "tokens=2*" %%A in ('reg query %%~K /v "InstallLocation" 2^>nul') do (
            if /I "%%A"=="REG_SZ" if not "%%B"=="" (
                if exist "%%~BISCC.exe" set "ISCC=%%~BISCC.exe"
                if not defined ISCC if exist "%%~B\ISCC.exe" set "ISCC=%%~B\ISCC.exe"
            )
        )
    )
)
for %%I in (
    "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
    "%ProgramFiles%\Inno Setup 6\ISCC.exe"
    "%LocalAppData%\Programs\Inno Setup 6\ISCC.exe"
) do (
    if not defined ISCC if exist "%%~I" set "ISCC=%%~I"
)

if not defined ISCC (
    echo [INFO] Nie znaleziono Inno Setup 6 ^(ISCC.exe^).
    echo Masz juz gotowe EXE w folderze "build\YT_Nexus_Hub.exe"!
    echo Mozesz je od razu zainstalowac klikajac "Zainstaluj_YT_Nexus.bat",
    echo albo doinstalowac Inno Setup 6 ^(jrsoftware.org^) i odpalic ten skrypt ponownie,
    echo zeby dostac pojedynczy plik Output\YT_Nexus_Setup_v3.10.5.exe.
    echo.
    pause
    exit /b 0
)

if not exist "%ISS_FILE%" (
    echo [BLAD] Brak pliku instalatora: %ISS_FILE%
    pause
    exit /b 1
)

echo [2/2] Budowanie instalatora Output\YT_Nexus_Setup_v3.10.5.exe...
"%ISCC%" "%ISS_FILE%"
if errorlevel 1 (
    echo [BLAD] Nie udalo sie zbudowac instalatora Inno Setup.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   GOTOWE! Instalator: Output\YT_Nexus_Setup_v3.10.5.exe
echo ============================================================
pause
