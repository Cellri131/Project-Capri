#define AppName "Capri"
#define AppVersion "1.0.0"
#ifndef SetupAppId
  #define SetupAppId "16527D35-723C-4CBC-B843-5DE49B65BA47"
#endif

[Setup]
AppId={{{#SetupAppId}}
AppName={#AppName}
AppVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\Capri
DefaultGroupName=Capri
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=dist
OutputBaseFilename=Capri-Setup
SetupIconFile=icon.ico
UninstallDisplayIcon={app}\icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
LicenseFile=LICENSE
CloseApplications=yes

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktop"; Description: "Créer un raccourci sur le bureau"; GroupDescription: "Raccourcis :"
Name: "startup"; Description: "Lancer Capri au démarrage de Windows"; GroupDescription: "Raccourcis :"; Flags: unchecked
Name: "voice"; Description: "Télécharger la voix de secours Piper (environ 65 Mo)"; GroupDescription: "Voix supplémentaire :"; Flags: unchecked

[Files]
Source: "*.py"; DestDir: "{app}"; Flags: ignoreversion
Source: "*.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "*.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "icon.png"; DestDir: "{app}"; Flags: ignoreversion
Source: "capri_french.safetensors"; DestDir: "{app}"; Flags: ignoreversion
Source: "requirements.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "requirements.txt"; Flags: dontcopy
Source: "phrases.txt"; DestDir: "{app}"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "assets\*"; DestDir: "{app}\assets"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "cache_sprites\*"; DestDir: "{app}\cache_sprites"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Capri"; Filename: "{app}\.capri-env\Scripts\pythonw.exe"; Parameters: """{app}\assistant_vocal.py"""; WorkingDir: "{app}"; IconFilename: "{app}\icon.ico"
Name: "{autodesktop}\Capri"; Filename: "{app}\.capri-env\Scripts\pythonw.exe"; Parameters: """{app}\assistant_vocal.py"""; WorkingDir: "{app}"; IconFilename: "{app}\icon.ico"; Tasks: desktop
Name: "{userstartup}\Capri"; Filename: "{app}\.capri-env\Scripts\pythonw.exe"; Parameters: """{app}\assistant_vocal.py"""; WorkingDir: "{app}"; IconFilename: "{app}\icon.ico"; Tasks: startup

[UninstallDelete]
Type: filesandordirs; Name: "{app}\.capri-env"

[Run]
Filename: "{app}\.capri-env\Scripts\pythonw.exe"; Parameters: """{app}\assistant_vocal.py"""; WorkingDir: "{app}"; Description: "Lancer Capri"; Flags: postinstall nowait skipifsilent

[Code]
const
  PythonURL = 'https://www.python.org/ftp/python/3.12.10/python-3.12.10-amd64.exe';
  PythonSHA256 = '67b5635e80ea51072b87941312d00ec8927c4db9ba18938f7ad2d27b328b95fb';

var
  PythonExe: String;

function PythonValide(const Exe: String): Boolean;
var
  Code: Integer;
begin
  Result := FileExists(Exe) and
    Exec(Exe, '-c "import sys,struct; sys.exit(0 if sys.version_info[:2] == (3,12) and struct.calcsize(''P'') == 8 else 1)"',
      '', SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 0);
end;

function ChercherPython(): String;
var
  Chemin: String;
begin
  Result := '';
  if RegQueryStringValue(HKCU64, 'Software\Python\PythonCore\3.12\InstallPath', '', Chemin) and
     PythonValide(AddBackslash(Chemin) + 'python.exe') then
    Result := AddBackslash(Chemin) + 'python.exe'
  else if RegQueryStringValue(HKLM64, 'Software\Python\PythonCore\3.12\InstallPath', '', Chemin) and
     PythonValide(AddBackslash(Chemin) + 'python.exe') then
    Result := AddBackslash(Chemin) + 'python.exe';
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
  EnvDir, EnvPython, Marqueur, PythonSetup: String;
begin
  Result := '';
  PythonExe := ChercherPython();
  if PythonExe = '' then begin
    if MsgBox('Python 3.12 64 bits est nécessaire. Le télécharger et l''installer pour votre compte Windows ?', mbConfirmation, MB_YESNO) <> IDYES then begin
      Result := 'Installation annulée : Python 3.12 64 bits est nécessaire.';
      exit;
    end;
    WizardForm.StatusLabel.Caption := 'Téléchargement de Python 3.12...';
    WizardForm.StatusLabel.Update;
    try
      DownloadTemporaryFile(PythonURL, 'python-3.12.10-amd64.exe', PythonSHA256, nil);
    except
      Result := 'Impossible de télécharger ou de vérifier Python : ' + GetExceptionMessage;
      exit;
    end;
    PythonSetup := ExpandConstant('{tmp}\python-3.12.10-amd64.exe');
    WizardForm.StatusLabel.Caption := 'Installation de Python 3.12...';
    WizardForm.StatusLabel.Update;
    if not Exec(PythonSetup, '/quiet InstallAllUsers=0 PrependPath=0 Include_launcher=0 Include_test=0',
      '', SW_SHOW, ewWaitUntilTerminated, Code) or (Code <> 0) then begin
      Result := 'L''installation de Python a échoué. Vérifiez votre connexion et relancez l''installateur.';
      exit;
    end;
    PythonExe := ChercherPython();
    if PythonExe = '' then begin
      Result := 'Python a été installé, mais Python 3.12 64 bits est introuvable. Relancez l''installateur.';
      exit;
    end;
  end;

  EnvDir := ExpandConstant('{app}\.capri-env');
  Marqueur := EnvDir + '\capri-installer.env';
  EnvPython := EnvDir + '\Scripts\python.exe';
  if DirExists(EnvDir) and not FileExists(Marqueur) then begin
    Result := 'Le dossier ' + EnvDir + ' existe déjà et ne semble pas appartenir à Capri. Choisissez un autre dossier.';
    exit;
  end;
  if not ForceDirectories(EnvDir) or not SaveStringToFile(Marqueur, 'Capri', False) then begin
    Result := 'Impossible de créer l''environnement de Capri dans ' + EnvDir;
    exit;
  end;
  if not PythonValide(EnvPython) then begin
    WizardForm.StatusLabel.Caption := 'Création de l''environnement Python...';
    WizardForm.StatusLabel.Update;
    if not Exec(PythonExe, '-m venv "' + EnvDir + '"', '', SW_SHOW,
      ewWaitUntilTerminated, Code) or (Code <> 0) or not PythonValide(EnvPython) then begin
      Result := 'Impossible de créer l''environnement Python de Capri. Fermez Capri et réessayez.';
      exit;
    end;
  end;
  ExtractTemporaryFile('requirements.txt');
  WizardForm.StatusLabel.Caption := 'Installation des dépendances (cela peut prendre plusieurs minutes)...';
  WizardForm.StatusLabel.Update;
  if not Exec(EnvPython, '-m pip install -r "' + ExpandConstant('{tmp}\requirements.txt') + '"',
    '', SW_SHOW, ewWaitUntilTerminated, Code) or (Code <> 0) then begin
    Result := 'L''installation des dépendances a échoué. Vérifiez la connexion et les messages affichés, puis relancez l''installateur.';
    exit;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Code: Integer;
begin
  if (CurStep = ssPostInstall) and WizardIsTaskSelected('voice') then begin
    WizardForm.StatusLabel.Caption := 'Installation de la voix de secours...';
    WizardForm.StatusLabel.Update;
    if not Exec(ExpandConstant('{app}\.capri-env\Scripts\python.exe'),
      '"' + ExpandConstant('{app}\installer_voix.py') + '"',
      ExpandConstant('{app}'), SW_SHOW, ewWaitUntilTerminated, Code) or (Code <> 0) then
      MsgBox('La voix de secours n''a pas pu être installée. Capri utilisera ses autres voix. Vous pourrez réessayer avec installer_voix.py.', mbError, MB_OK);
  end;
end;
