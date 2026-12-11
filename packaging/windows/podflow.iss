#define MyAppName "PodFlow"
#define MyAppVersion GetEnv("PODFLOW_VERSION")
#define MyAppSource GetEnv("PODFLOW_BUILD_DIR")
#define MyAppArch GetEnv("PODFLOW_ARCH")
#define MyAppRef GetEnv("PODFLOW_REF")
#define MyOutputDir GetEnv("PODFLOW_OUTPUT_DIR")

[Setup]
AppId={{1E08B5B1-BC00-4F14-9B9A-871BED589334}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher=R-Win-94
DefaultDirName={autopf}\PodFlow
DefaultGroupName=PodFlow
UninstallDisplayName=PodFlow
UninstallDisplayIcon={app}\podflow.exe
ArchitecturesAllowed=x64compatible arm64
ArchitecturesInstallIn64BitMode=x64compatible arm64
PrivilegesRequired=admin
OutputDir={#MyOutputDir}
OutputBaseFilename=PodFlow-{#MyAppRef}-windows-{#MyAppArch}-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "german"; MessagesFile: "compiler:Languages\German.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional icons:"

[Files]
Source: "{#MyAppSource}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\PodFlow"; Filename: "{app}\podflow.exe"
Name: "{autodesktop}\PodFlow"; Filename: "{app}\podflow.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\podflow.exe"; Description: "Launch PodFlow"; Flags: nowait postinstall skipifsilent
