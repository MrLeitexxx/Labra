; Windows installer, made with Inno Setup 6. Built by tool/release.ps1, which
; passes AppVersion, SourceDir (the built app) and OutputDir.

; Another name and GUID make an installer to test, apart from the real app.
#ifndef AppName
  #define AppName "Labra"
#endif
; Identifies the app to Windows. Never change it, or updates install twice.
#ifndef AppGuid
  #define AppGuid "249A4259-6438-46C5-80A2-3909E01FE673"
#endif
; What Windows calls the files that the app opens.
#define FileKind StringChange(AppName, " ", "")
#define OpenCommand '"""{app}\labra.exe"" ""%1"""'

[Setup]
AppId={{{#AppGuid}}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Leitex
AppPublisherURL=https://mrleitexxx.github.io/Labra-site/
; For the current user only, so no administrator password is needed.
PrivilegesRequired=lowest
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
CloseApplications=yes
ChangesAssociations=yes
WizardStyle=modern
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\labra.exe
UninstallDisplayName={#AppName}
VersionInfoVersion={#AppVersion}
OutputDir={#OutputDir}
OutputBaseFilename={#AppName}-{#AppVersion}-windows-setup
Compression=lzma2
SolidCompression=yes

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "it"; MessagesFile: "compiler:Languages\Italian.isl"

[CustomMessages]
en.ProjectFile=Labra project
it.ProjectFile=Progetto Labra

[Tasks]
Name: desktopicon; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Files of an older version that the new one no longer has.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\labra.exe"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\labra.exe"; Tasks: desktopicon

[Registry]
; Labra's own projects open in Labra.
Root: HKA; Subkey: "Software\Classes\{#FileKind}.Project"; ValueType: string; ValueData: "{cm:ProjectFile}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\{#FileKind}.Project\DefaultIcon"; ValueType: string; ValueData: "{app}\labra.exe,0"
Root: HKA; Subkey: "Software\Classes\{#FileKind}.Project\shell\open\command"; ValueType: string; ValueData: {#OpenCommand}
Root: HKA; Subkey: "Software\Classes\.labra"; Flags: uninsdeletekeyifempty
Root: HKA; Subkey: "Software\Classes\.labra"; ValueType: string; ValueData: "{#FileKind}.Project"; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.labra\OpenWithProgids"; ValueType: string; ValueName: "{#FileKind}.Project"; ValueData: ""; Flags: uninsdeletevalue uninsdeletekeyifempty

; Charts of other programs keep opening as before, and Labra is one more
; choice under "Open with". It must stay out of their OpenWithProgids: there,
; Windows let Labra take over the .oxs files of WinStitch.
Root: HKA; Subkey: "Software\Classes\Applications\labra.exe"; ValueType: string; ValueName: "FriendlyAppName"; ValueData: "{#AppName}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\labra.exe\shell\open\command"; ValueType: string; ValueData: {#OpenCommand}
#define Chart(str Type) 'Root: HKA; Subkey: "Software\Classes\Applications\labra.exe\SupportedTypes"; ValueType: string; ValueName: ".' + Type + '"; ValueData: ""'
#emit Chart("oxs")
#emit Chart("bizzilla")
#emit Chart("fcjson")
#emit Chart("pat")
#emit Chart("xsd")
#emit Chart("pdf")
#emit Chart("xml")

[Run]
Filename: "{app}\labra.exe"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; Settings and projects are in %APPDATA%\Leitex\Labra. Uninstalling keeps them.
