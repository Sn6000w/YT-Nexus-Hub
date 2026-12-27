@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
title Instalator YT Nexus Hub v3.7.5

set "APP_DIR=%LocalAppData%\YT Nexus Hub"
set "SRC_EXE=%~dp0build\YT_Nexus_Hub.exe"
set "SRC_AHK=%~dp0YouTube NEXUS Hub - YT Random TIME v3.7.5.ahk"
set "SRC_ICO=%~dp0yt_nexus.ico"
set "FOLDER_NAME=YT Nexus Updates"
set "UPDATE_DIR=%USERPROFILE%\Downloads\%FOLDER_NAME%"
set "REG_KEY=HKCU\Software\YT_Nexus_Hub"

set "DEFAULT_UPDATE_DIR=%UPDATE_DIR%"
for /f "tokens=2*" %%A in ('reg query "%REG_KEY%" /v "FolderAktualizacji" 2^>nul') do (
    if /I "%%A"=="REG_SZ" if not "%%B"=="" set "UPDATE_DIR=%%B"
)
echo "%UPDATE_DIR%" | findstr /I "Python" >nul 2>&1 && set "UPDATE_DIR=%DEFAULT_UPDATE_DIR%"

echo ============================================================
echo   Instalator YT Nexus Hub v3.7.5
echo ============================================================
echo.

if not exist "%APP_DIR%" mkdir "%APP_DIR%"

echo Zamykanie ewentualnej dzialajacej instancji...
taskkill /F /IM YT_Nexus_Hub.exe >nul 2>&1
taskkill /F /IM "YouTube NEXUS Hub.exe" >nul 2>&1
taskkill /F /FI "WINDOWTITLE eq YT Nexus Hub*" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { ($_.Name -match '^(YT_Nexus_Hub|YouTube NEXUS Hub|AutoHotkey).*\.exe$' -and $_.CommandLine -match 'YT_Nexus_Hub|YouTube NEXUS Hub|\.nexus_core\.ahk') -or $_.Name -match '^(YT_Nexus_Hub|YouTube NEXUS Hub)\.exe$' } | Where-Object { $_.ProcessId -ne $PID } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1
timeout /t 1 /nobreak >nul

del /F /Q "%APP_DIR%\YouTube NEXUS Hub - YT Random TIME v*.ahk" >nul 2>&1
del /F /Q "%APP_DIR%\Odinstaluj_YT_Nexus.bat" >nul 2>&1
del /F /Q "%APP_DIR%\Ustaw_Folder_Update.bat" >nul 2>&1

if exist "%SRC_ICO%" copy /Y "%SRC_ICO%" "%APP_DIR%\yt_nexus.ico" >nul 2>&1

echo.
echo Aktualny folder aktualizacji ^(dla trybu ZIP^):
echo   %UPDATE_DIR%
echo Czy chcesz zmienic folder aktualizacji? [T/N, domyslnie N]
set "WYBOR="
set /p "WYBOR=> "
if /I "%WYBOR%"=="T" (
    set "PICKED="
    for /f "delims=" %%P in ('powershell -NoProfile -Sta -Command "Add-Type -AssemblyName System.Windows.Forms; $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = 'Wybierz folder aktualizacji'; $d.ShowNewFolderButton = $true; if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; Write-Output $d.SelectedPath }"') do (
        set "PICKED=%%P"
    )
    if defined PICKED call :ResolveUpdateDir
)

if not exist "%UPDATE_DIR%" mkdir "%UPDATE_DIR%" >nul 2>&1
reg add "%REG_KEY%" /v "FolderAktualizacji" /t REG_SZ /d "%UPDATE_DIR%" /f >nul

echo Instalowanie aplikacji, migracja plikow z Pulpitu i tworzenie skrotow...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$ErrorActionPreference = 'Stop'; " ^
    "$appDir = $env:APP_DIR; $srcExe = $env:SRC_EXE; $srcAhk = $env:SRC_AHK; " ^
    "$desk1 = [Environment]::GetFolderPath('Desktop'); $desk2 = $env:USERPROFILE + '\Desktop'; " ^
    "$desks = @($desk1); if ($desk2 -and ($desk2.ToLower() -ne $desk1.ToLower()) -and (Test-Path -LiteralPath $desk2)) { $desks += $desk2 }; " ^
    "$q = [char]34; $celExe = $appDir + '\YT_Nexus_Hub.exe'; $celCore = $appDir + '\.nexus_core.ahk'; $celAhk = $appDir + '\YT_Nexus_Hub.ahk'; " ^
    "$icoFile = $appDir + '\yt_nexus.ico'; " ^
    "$regDir = ''; foreach ($rk in @('HKLM:\SOFTWARE\AutoHotkey', 'HKCU:\SOFTWARE\AutoHotkey')) { try { $id = (Get-ItemProperty -Path $rk -Name 'InstallDir' -ErrorAction SilentlyContinue).InstallDir; if ($id) { $regDir = $id.Trim([char]34, ' ', '\'); break } } catch {} }; " ^
    "$ahk64 = ''; foreach ($p in @($env:ProgramFiles + '\AutoHotkey\v2\AutoHotkey64.exe', $env:LocalAppData + '\Programs\AutoHotkey\v2\AutoHotkey64.exe', ${env:ProgramFiles(x86)} + '\AutoHotkey\v2\AutoHotkey64.exe', $(if ($regDir) { $regDir + '\v2\AutoHotkey64.exe' }), $(if ($regDir) { $regDir + '\AutoHotkey64.exe' }))) { if ($p -and (Test-Path -LiteralPath $p)) { $ahk64 = $p; break } }; " ^
    "$ahk2exe = ''; foreach ($p in @($env:ProgramFiles + '\AutoHotkey\Compiler\Ahk2Exe.exe', ${env:ProgramFiles(x86)} + '\AutoHotkey\Compiler\Ahk2Exe.exe', $env:LocalAppData + '\Programs\AutoHotkey\Compiler\Ahk2Exe.exe', $(if ($regDir) { $regDir + '\Compiler\Ahk2Exe.exe' }))) { if ($p -and (Test-Path -LiteralPath $p)) { $ahk2exe = $p; break } }; " ^
    "$hostCands = @($celExe); foreach ($dk in $desks) { $hostCands += @($dk + '\YouTube NEXUS Hub.exe', $dk + '\YT_Nexus_Hub.exe') }; $hostCands += @($env:ProgramFiles + '\YT Nexus Hub\YT_Nexus_Hub.exe', $env:LocalAppData + '\Programs\YT Nexus Hub\YT_Nexus_Hub.exe'); " ^
    "$foundHost = ''; foreach ($hc in $hostCands) { if ($hc -and (Test-Path -LiteralPath $hc)) { $foundHost = $hc; break } }; " ^
    "$mode = ''; $launchExe = ''; $launchArgs = ''; $scTarget = ''; $scArgs = ''; $scIcon = ''; " ^
    "if (Test-Path -LiteralPath $srcExe) { " ^
    "  Copy-Item -LiteralPath $srcExe -Destination $celExe -Force; " ^
    "  Remove-Item -LiteralPath $celAhk, $celCore -Force -ErrorAction SilentlyContinue; " ^
    "  $mode = 'EXE'; $scTarget = $celExe; $scArgs = ''; $scIcon = $celExe + ',0'; $launchExe = $celExe; " ^
    "} elseif ($ahk2exe -ne '' -and (Test-Path -LiteralPath $srcAhk)) { " ^
    "  $tmpExe = $env:TEMP + '\YT_Nexus_Build_' + $PID + '.exe'; Remove-Item -LiteralPath $tmpExe -Force -ErrorAction SilentlyContinue; " ^
    "  $cArgStr = '/in ' + $q + $srcAhk + $q + ' /out ' + $q + $tmpExe + $q; if ($ahk64 -ne '') { $cArgStr += ' /base ' + $q + $ahk64 + $q }; if (Test-Path -LiteralPath $icoFile) { $cArgStr += ' /icon ' + $q + $icoFile + $q }; " ^
    "  $pComp = Start-Process -FilePath $ahk2exe -ArgumentList $cArgStr -Wait -WindowStyle Hidden -PassThru; " ^
    "  if ($pComp.ExitCode -eq 0 -and (Test-Path -LiteralPath $tmpExe)) { Move-Item -LiteralPath $tmpExe -Destination $celExe -Force; Remove-Item -LiteralPath $celAhk, $celCore -Force -ErrorAction SilentlyContinue; $mode = 'EXE'; $scTarget = $celExe; $scArgs = ''; $scIcon = $celExe + ',0'; $launchExe = $celExe } else { Remove-Item -LiteralPath $tmpExe -Force -ErrorAction SilentlyContinue } " ^
    "}; " ^
    "if ($mode -eq '' -and $foundHost -ne '' -and (Test-Path -LiteralPath $srcAhk)) { " ^
    "  if ($foundHost.ToLower() -ne $celExe.ToLower()) { Copy-Item -LiteralPath $foundHost -Destination $celExe -Force }; " ^
    "  if (Test-Path -LiteralPath $celCore) { attrib -h -s $celCore 2>$null }; " ^
    "  Copy-Item -LiteralPath $srcAhk -Destination $celCore -Force; attrib +h $celCore 2>$null; " ^
    "  Remove-Item -LiteralPath $celAhk -Force -ErrorAction SilentlyContinue; " ^
    "  $mode = 'HOST_SCRIPT'; $scTarget = $celExe; $scArgs = '/script ' + $q + $celCore + $q; $scIcon = $celExe + ',0'; $launchExe = $celExe; $launchArgs = $scArgs; " ^
    "} elseif ($mode -eq '' -and $ahk64 -ne '' -and (Test-Path -LiteralPath $srcAhk)) { " ^
    "  Copy-Item -LiteralPath $srcAhk -Destination $celAhk -Force; Remove-Item -LiteralPath $celCore -Force -ErrorAction SilentlyContinue; " ^
    "  $mode = 'AHK_V2'; $scTarget = $ahk64; $scArgs = $q + $celAhk + $q; $scIcon = $(if (Test-Path -LiteralPath $icoFile) { $icoFile } else { $ahk64 + ',0' }); $launchExe = $ahk64; $launchArgs = $scArgs; " ^
    "}; " ^
    "if ($mode -eq '') { Write-Host '[BLAD] Brak AutoHotkey v2 oraz brak istniejacego pliku YouTube NEXUS Hub.exe! Zainstaluj AutoHotkey v2 z https://www.autohotkey.com/ lub uruchom instalator gdy stare EXE jest na Pulpicie.'; exit 1 }; " ^
    "if (Test-Path -LiteralPath $icoFile) { $scIcon = $icoFile }; " ^
    "foreach ($dk in $desks) { " ^
    "  foreach ($oldF in @('YT_Nexus_Hub.ahk', '.nexus_core.ahk', 'YouTube NEXUS Hub.exe', 'YT_Nexus_Hub.exe')) { " ^
    "    $fp = Join-Path $dk $oldF; if (Test-Path -LiteralPath $fp) { for ($r=0; $r -lt 8; $r++) { try { Remove-Item -LiteralPath $fp -Force -ErrorAction Stop; break } catch { Start-Sleep -Milliseconds 250 } } } " ^
    "  } " ^
    "}; " ^
    "$ws = New-Object -ComObject WScript.Shell; " ^
    "$mk = { param($lp, $extra) $sc = $ws.CreateShortcut($lp); $sc.TargetPath = $scTarget; $sc.Arguments = ($scArgs + $(if ($extra) { $(if ($scArgs) { ' ' } else { '' }) + $extra } else { '' })); $sc.WorkingDirectory = $appDir; if ($scIcon) { $sc.IconLocation = $scIcon }; $sc.Save() }; " ^
    "& $mk ($desk1 + '\YT Nexus Hub.lnk') ''; " ^
    "$sm = [Environment]::GetFolderPath('Programs') + '\YT Nexus Hub'; New-Item -ItemType Directory -Force -Path $sm | Out-Null; " ^
    "& $mk ($sm + '\YT Nexus Hub.lnk') ''; " ^
    "Remove-Item -LiteralPath ($sm + '\Ustaw folder aktualizacji.lnk'), ($sm + '\Odinstaluj YT Nexus Hub.lnk') -Force -ErrorAction SilentlyContinue; " ^
    "$st = [Environment]::GetFolderPath('Startup') + '\YT_Nexus_Hub.lnk'; " ^
    "$autoVal = 1; try { $rv = (Get-ItemProperty -Path 'HKCU:\Software\YT_Nexus_Hub' -Name 'Autostart' -ErrorAction SilentlyContinue).Autostart; if ($null -ne $rv) { $autoVal = [int]$rv } } catch {}; " ^
    "if ($autoVal -eq 1) { & $mk $st '/tray' } else { Remove-Item -LiteralPath $st -Force -ErrorAction SilentlyContinue }; " ^
    "try { Start-Process -FilePath 'ie4uinit.exe' -ArgumentList '-show' -WindowStyle Hidden -ErrorAction SilentlyContinue } catch {}; " ^
    "Write-Host ('[OK] Tryb instalacji: ' + $mode); " ^
    "if ($launchArgs -ne '') { Start-Process -FilePath $launchExe -ArgumentList $launchArgs } else { Start-Process -FilePath $launchExe }"

if errorlevel 1 (
    echo.
    echo [BLAD] Instalacja nie powiodla sie. Sprawdz komunikat powyzej.
    pause
    exit /b 1
)

echo.
echo [OK] YT Nexus Hub v3.7.5 zostal zainstalowany w:
echo      %APP_DIR%
echo [OK] Pulpit zostal wyczyszczony - zostal jeden czysty skrot YT Nexus Hub z ikona.
echo.
timeout /t 2 >nul
exit /b 0

:ResolveUpdateDir
if "%PICKED:~-1%"=="\" set "PICKED=%PICKED:~0,-1%"
if "%PICKED:~1%"==":" (
    set "UPDATE_DIR=%PICKED%\%FOLDER_NAME%"
    exit /b 0
)
for %%I in ("%PICKED%") do set "LAST_NAME=%%~nxI"
if /I "%LAST_NAME%"=="Downloads" (set "UPDATE_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Pobrane"   (set "UPDATE_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Desktop"   (set "UPDATE_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Pulpit"    (set "UPDATE_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Documents" (set "UPDATE_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
if /I "%LAST_NAME%"=="Dokumenty" (set "UPDATE_DIR=%PICKED%\%FOLDER_NAME%" & exit /b 0)
set "UPDATE_DIR=%PICKED%"
exit /b 0
