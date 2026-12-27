; Inno Setup Script — YT Nexus Hub v3.7.5
; Kompilacja: kliknij prawym -> Compile (lub uruchom Zbuduj_EXE_i_Instalator.bat)

#define MyAppName "YT Nexus Hub"
#define MyAppVersion "3.7.5"
#define MyAppPublisher "YT Nexus"
#define MyAppExeName "YT_Nexus_Hub.exe"

[Setup]
AppId={{8F4C9E2A-4D7B-4A1E-9C35-1B6E2A0F5D88}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=Output
OutputBaseFilename=YT_Nexus_Setup_v{#MyAppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
UninstallDisplayIcon={app}\{#MyAppExeName}

[Languages]
Name: "polish"; MessagesFile: "compiler:Languages\Polish.isl"

[Tasks]
Name: "desktopicon"; Description: "Utwórz skrót na pulpicie"; GroupDescription: "Dodatkowe zadania:"
Name: "autostart"; Description: "Uruchamiaj w tle przy starcie Windows (/tray)"; GroupDescription: "Dodatkowe zadania:"

[Files]
Source: "build\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Odinstaluj {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon
Name: "{userstartup}\YT_Nexus_Hub"; Filename: "{app}\{#MyAppExeName}"; Parameters: "/tray"; Tasks: autostart

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Uruchom {#MyAppName}"; Flags: nowait postinstall skipifsilent

[InstallDelete]
Type: files; Name: "{app}\YT_Nexus_Hub.ahk"
Type: files; Name: "{app}\.nexus_core.ahk"
Type: files; Name: "{app}\Ustaw_Folder_Update.bat"
Type: files; Name: "{app}\Odinstaluj_YT_Nexus.bat"
Type: files; Name: "{app}\YouTube NEXUS Hub - YT Random TIME v*.ahk"
Type: files; Name: "{localappdata}\YT Nexus Hub\.nexus_core.ahk"
Type: files; Name: "{localappdata}\YT Nexus Hub\YT_Nexus_Hub.ahk"

[Registry]
Root: HKCU; Subkey: "Software\YT_Nexus_Hub"; ValueType: dword; ValueName: "Autostart"; ValueData: "1"; Tasks: autostart
Root: HKCU; Subkey: "Software\YT_Nexus_Hub"; ValueType: dword; ValueName: "Autostart"; ValueData: "0"; Tasks: not autostart
Root: HKCU; Subkey: "Software\YT_Nexus_Hub"; Flags: dontcreatekey uninsdeletekey
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueName: "YT_Nexus_Hub"; Flags: dontcreatekey uninsdeletevalue

[UninstallDelete]
Type: files; Name: "{userstartup}\YT_Nexus_Hub.lnk"
Type: files; Name: "{app}\YT_Nexus_Hub.ahk"
Type: files; Name: "{app}\.nexus_core.ahk"
Type: files; Name: "{app}\YouTube NEXUS Hub - YT Random TIME v*.ahk"
Type: files; Name: "{localappdata}\YT Nexus Hub\YT_Nexus_Hub.exe"
Type: files; Name: "{localappdata}\YT Nexus Hub\YT_Nexus_Hub.ahk"
Type: files; Name: "{localappdata}\YT Nexus Hub\.nexus_core.ahk"
Type: files; Name: "{localappdata}\YT Nexus Hub\yt_nexus.ico"
Type: files; Name: "{localappdata}\YT Nexus Hub\YouTube NEXUS Hub - YT Random TIME v*.ahk"
Type: dirifempty; Name: "{localappdata}\YT Nexus Hub"

[Code]
procedure ZamknijProcesyYTNexus();
var
  ResultCode: Integer;
begin
  Exec('taskkill.exe', '/F /IM YT_Nexus_Hub.exe', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Exec('taskkill.exe', '/F /IM "YouTube NEXUS Hub.exe"', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Exec('powershell.exe',
    '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -match ''^(YT_Nexus_Hub|YouTube NEXUS Hub|AutoHotkey).*\.exe$'' -and $_.CommandLine -match ''YT_Nexus_Hub|YouTube NEXUS Hub|\.nexus_core\.ahk'' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"',
    '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  ZamknijProcesyYTNexus();
  Result := '';
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then
    ZamknijProcesyYTNexus();
end;
