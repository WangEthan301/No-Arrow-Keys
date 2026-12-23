; Makes noArrowKeys-Setup.exe with Inno Setup 6.7 or later.
; GitHub runs it after making build\noArrowKeys.exe. See .github\workflows\build.yml.

#ifndef App
  #define App "..\build\noArrowKeys.exe"
#endif
#define Version GetFileProductVersion(App)
#define Repo "https://github.com/WangEthan301/No-Arrow-Keys"

[Setup]
AppId=noArrowKeys
AppName=noArrowKeys
AppVersion={#Version}
AppPublisher=CheesyintheHead
AppPublisherURL={#Repo}
AppSupportURL={#Repo}/issues
VersionInfoVersion={#Version}

; For this user only, in %LocalAppData%\Programs, so Windows doesn't ask for an administrator.
PrivilegesRequired=lowest
DefaultDirName={autopf}\noArrowKeys
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0

; One page with a checkbox, then the last page.
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
WizardStyle=modern dynamic
SetupIconFile=..\assets\noArrowKeys.ico
UninstallDisplayIcon={app}\noArrowKeys.exe

; The checkbox shows what's set now instead of what was chosen last time.
UsePreviousTasks=no

; This only protects installers that run as administrator, and the app would inherit it.
RedirectionGuard=no

OutputDir=..\build
OutputBaseFilename=noArrowKeys-Setup
SolidCompression=yes

[Messages]
WizardSelectTasks=Install noArrowKeys
SelectTasksDesc=Hold Caps Lock and use I, J, K and L as arrow keys.
SelectTasksLabel2=noArrowKeys runs in the background. Let it start with Windows if you want the keys to work every time you sign in.
FinishedHeadingLabel=noArrowKeys is installed
FinishedLabel=Hold Caps Lock and press I, J, K or L to move up, left, down or right.%n%nTo change the border colour or exit, right-click the icon with a white exclamation mark near the clock. It may be behind the ^ arrow.
ConfirmUninstall=Do you want to remove %1? This also deletes your saved border colour.

[Tasks]
Name: startup; Description: "Start with Windows"; Check: StartsWithWindows
Name: startup; Description: "Start with Windows"; Check: not StartsWithWindows; Flags: unchecked

[Files]
Source: "{#App}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\licenses\AutoHotkey.txt"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\noArrowKeys"; Filename: "{app}\noArrowKeys.exe"

[Run]
Filename: "{app}\noArrowKeys.exe"; Description: "Open noArrowKeys"; Flags: nowait postinstall

[UninstallRun]
Filename: "{app}\noArrowKeys.exe"; Parameters: "/uninstall"; Flags: skipifdoesntexist; RunOnceId: "uninstall"

[UninstallDelete]
Type: files; Name: "{userappdata}\noArrowKeys\settings.ini"
Type: dirifempty; Name: "{userappdata}\noArrowKeys"

[Code]
// The app does these jobs itself, so the installer and the tray menu always agree.
// Returns the app's answer, or -1 if it isn't installed yet.
function AskApp(const Command: String): Integer;
var
  Answer: Integer;
begin
  if not Exec(ExpandConstant('{app}\noArrowKeys.exe'), Command, '', SW_HIDE, ewWaitUntilTerminated, Answer) then
    Answer := -1;
  Log(Format('noArrowKeys.exe %s: %d', [Command, Answer]));
  Result := Answer;
end;

// The box starts ticked on a first install.
function StartsWithWindows: Boolean;
begin
  Result := AskApp('/starts-with-windows') <> 0;
end;

// The page with the checkbox is the last one before installing.
procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpSelectTasks then
    WizardForm.NextButton.Caption := SetupMessage(msgButtonInstall);
end;

// The webpage puts the picked colour in this file's name, such as noArrowKeys-Setup-FF3B30.exe.
// A browser may add to it, as in noArrowKeys-Setup-FF3B30 (1).exe. Returns '' if there's no colour.
function PickedColour: String;
var
  Name, Colour: String;
  Start, I: Integer;
begin
  Result := '';
  Name := Uppercase(ExtractFileName(ExpandConstant('{srcexe}')));
  Start := Pos('-SETUP-', Name);
  if Start = 0 then
    Exit;
  Colour := Copy(Name, Start + 7, 6);
  for I := 1 to 6 do
    if Pos(Copy(Name, Start + 6 + I, 1), '0123456789ABCDEF') = 0 then
      Exit;
  if Pos(Copy(Name, Start + 13, 1), '. (') = 0 then
    Exit;
  Result := Colour;
end;

function CantClose(const WhatNext: String): String;
begin
  Result := 'noArrowKeys is open and Windows won''t let this program close it. It may be running as administrator.'
    + #13#10#13#10 + 'Close it from its tray icon, then ' + WhatNext + ' again.';
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  if AskApp('/close') = 1 then
    Result := CantClose('run the installer');
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Command: String;
begin
  if CurStep = ssPostInstall then
  begin
    if WizardIsTaskSelected('startup') then
      Command := '/startup-on'
    else
      Command := '/startup-off';
    if AskApp(Command) <> 0 then
      SuppressibleMsgBox('Start with Windows couldn''t be changed. You can try again from the tray icon.', mbError, MB_OK, IDOK);
    if (PickedColour <> '') and (AskApp('/colour ' + PickedColour) <> 0) then
      SuppressibleMsgBox('Your border colour couldn''t be saved. You can choose it again from the tray icon.', mbError, MB_OK, IDOK);
  end;
end;

// For when something else has deleted the app, such as an antivirus. The .ahk uses the same name
// for its shortcut, so this checks what the shortcut opens.
procedure DeleteOwnShortcut;
var
  Shell, Shortcut: Variant;
  Name: String;
begin
  Name := ExpandConstant('{userstartup}\noArrowKeys.lnk');
  try
    Shell := CreateOleObject('WScript.Shell');
    Shortcut := Shell.CreateShortcut(Name);
    if CompareText(Shortcut.TargetPath, ExpandConstant('{app}\noArrowKeys.exe')) = 0 then
      DeleteFile(Name);
  except
    Log(GetExceptionMessage);
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  // The first step, before anything is removed.
  if (CurUninstallStep = usAppMutexCheck) and (AskApp('/close') = 1) then
  begin
    SuppressibleMsgBox(CantClose('uninstall it'), mbError, MB_OK, IDOK);
    Abort;
  end;
  if (CurUninstallStep = usUninstall) and not FileExists(ExpandConstant('{app}\noArrowKeys.exe')) then
    DeleteOwnShortcut;
end;
