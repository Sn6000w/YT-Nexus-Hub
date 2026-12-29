@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title YT Nexus Hub v3.10.0 - Wybor folderu aktualizacji

set "REG_KEY=HKCU\Software\YT_Nexus_Hub"
set "FOLDER_NAME=YT Nexus Updates"
set "DEFAULT_DIR=%USERPROFILE%\Downloads\%FOLDER_NAME%"

echo ============================================================
echo   YT Nexus Hub v3.10.0 - Wybor folderu z aktualizacjami
echo ============================================================
echo.
echo Domyslny folder na tym PC:
echo   %DEFAULT_DIR%
echo.

set "CUR_DIR="
for /f "tokens=2*" %%A in ('reg query "%REG_KEY%" /v "FolderAktualizacji" 2^>nul') do (
    if /I "%%A"=="REG_SZ" if not "%%B"=="" set "CUR_DIR=%%B"
)
if defined CUR_DIR (
    echo Aktualnie zapisana sciezka w rejestrze:
    echo   %CUR_DIR%
    echo.
)

set "PICKED="
for /f "delims=" %%P in ('powershell -NoProfile -Sta -Command "Add-Type -AssemblyName System.Windows.Forms; $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = 'Wybierz dokladny folder na aktualizacje YT Nexus (podfolder YT Nexus Updates dodawany jest tylko dla dysku lub Pobrane/Pulpit/Dokumenty)'; $d.ShowNewFolderButton = $true; if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; Write-Output $d.SelectedPath }"') do (
    set "PICKED=%%P"
)

if not defined PICKED (
    if defined CUR_DIR (
        echo [INFO] Anulowano wybor. Zachowuje dotychczasowe ustawienie bez tworzenia folderow:
        echo        %CUR_DIR%
        echo.
        pause
        exit /b 0
    ) else (
        echo [INFO] Nie wybrano folderu. Ustawiam domyslny:
        echo        %DEFAULT_DIR%
        set "FINAL_DIR=%DEFAULT_DIR%"
    )
) else (
    call :ResolveFinalDir
)

if not exist "%FINAL_DIR%" mkdir "%FINAL_DIR%" >nul 2>&1
reg add "%REG_KEY%" /v "FolderAktualizacji" /t REG_SZ /d "%FINAL_DIR%" /f >nul

echo.
echo [OK] Zapisano folder aktualizacji:
echo      %FINAL_DIR%
echo.
echo Wrzucone tam pliki .exe / .zip / .ahk z wyzsza wersja (np. YT Nexus 3.10.5.zip)
echo beda wykrywane automatycznie przez YT Nexus Hub (bez potrzeby restartu).
echo.
pause
exit /b 0

:ResolveFinalDir
if "%PICKED:~-1%"=="\" set "PICKED=%PICKED:~0,-1%"
if "%PICKED:~1%"==":" (
    set "FINAL_DIR=%PICKED%\%FOLDER_NAME%"
    exit /b 0
)
for %%I in ("%PICKED%") do set "LAST_NAME=%%~nxI"
if /I "%LAST_NAME%"=="Downloads" (set "FINAL_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Pobrane"   (set "FINAL_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Desktop"   (set "FINAL_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Pulpit"    (set "FINAL_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Documents" (set "FINAL_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Dokumenty" (set "FINAL_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
set "FINAL_DIR=%PICKED%"
exit /b 0
