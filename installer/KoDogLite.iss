; KoDog Lite Windows 安装与卸载。
#ifndef AppVersion
  #error Pass the Cargo workspace version with /DAppVersion.
#endif
#define AppId "KoDogLite.Windows"
#define AppName "KoDog Lite"
#define AppExe "kugou-lite.exe"

[Setup]
AppId={#AppId}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=KoDog Lite
AppPublisherURL=https://github.com/yourpapayouknow/KoDogMusic
DefaultDirName={localappdata}\Programs\KoDogLite
DefaultGroupName={#AppName}
DisableDirPage=no
DisableProgramGroupPage=yes
DisableWelcomePage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.17763
ShowLanguageDialog=yes
WizardStyle=modern
SetupIconFile=..\assets\icon.ico
UninstallDisplayIcon={app}\{#AppExe}
Uninstallable=yes
CloseApplications=force
CloseApplicationsFilter={#AppExe}
RestartApplications=no
OutputDir=..\target\installer
OutputBaseFilename=KoDogLite-v{#AppVersion}-x64-Setup
VersionInfoVersion={#AppVersion}

[Languages]
Name: "zhcn"; MessagesFile: "languages\ChineseSimplified.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "..\target\x86_64-pc-windows-msvc\release\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: postinstall nowait skipifsilent unchecked

[CustomMessages]
zhcn.FolderPrompt=选择安装目录
en.FolderPrompt=Select the installation folder
zhcn.RemoveData=同时删除本地账户、歌单、设置和默认封面缓存吗？%n%n%1
en.RemoveData=Also remove local account data, playlists, settings, and the default artwork cache?%n%n%1
zhcn.CleanupFailed=部分本地数据未能删除。请关闭播放器后检查此目录。%n%n%1
en.CleanupFailed=Some local data could not be deleted. Close the player and check this folder.%n%n%1

[Code]
var
  Upgrading: Boolean;

// 用系统目录选择器更新安装路径。
procedure pickdir(Sender: TObject);
var
  Directory, Parent: String;
begin
  Directory := WizardDirValue;
  while not DirExists(Directory) do begin
    Parent := ExtractFileDir(Directory);
    if Parent = Directory then begin
      Directory := '';
      Break;
    end;
    Directory := Parent;
  end;
  if BrowseForFolder(CustomMessage('FolderPrompt'), Directory, False) then
    WizardForm.DirEdit.Text := Directory;
end;

// 升级沿用原目录，首次安装可浏览目录。
procedure InitializeWizard();
var
  InstalledDir: String;
begin
  Upgrading := RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{#AppId}_is1',
    'InstallLocation', InstalledDir) and (InstalledDir <> '');
  if Upgrading then
    WizardForm.DirEdit.Text := RemoveBackslashUnlessRoot(InstalledDir);
  WizardForm.DirBrowseButton.OnClick := @pickdir;
end;

// 升级跳过目录选择页。
function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := Upgrading and (PageID = wpSelectDir);
end;

// 删除已知应用文件，保留同目录内的其他文件。
function clnfiles(const Directory, Mask: String): Boolean;
var
  Entry: TFindRec;
  Path: String;
begin
  Result := True;
  if FindFirst(AddBackslash(Directory) + Mask, Entry) then begin
    try
      repeat
        if Entry.Attributes and FILE_ATTRIBUTE_DIRECTORY = 0 then begin
          Path := AddBackslash(Directory) + Entry.Name;
          if not DeleteFile(Path) then begin
            Log('Could not delete ' + Path);
            Result := False;
          end;
        end;
      until not FindNext(Entry);
    finally
      FindClose(Entry);
    end;
  end;
end;

// 检查数据目录是否重定向到其他位置。
function linkdir(const Directory: String): Boolean;
var
  Entry: TFindRec;
begin
  Result := False;
  if FindFirst(Directory, Entry) then begin
    Result := Entry.Attributes and FILE_ATTRIBUTE_REPARSE_POINT <> 0;
    FindClose(Entry);
  end;
end;

// 在卸载后按确认结果清理本地数据。
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ProfileDir, DataDir, ArtworkDir: String;
  Clean: Boolean;
begin
  if (CurUninstallStep <> usPostUninstall) or UninstallSilent then
    Exit;
  ProfileDir := GetEnv('LOCALAPPDATA');
  if ProfileDir = '' then
    Exit;
  DataDir := AddBackslash(ProfileDir) + 'KoDogLite';
  if not DirExists(DataDir) then
    Exit;
  if MsgBox(FmtMessage(CustomMessage('RemoveData'), [DataDir]), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) <> IDYES then
    Exit;
  Clean := not linkdir(DataDir);
  if Clean then begin
    Clean := clnfiles(DataDir, 'secrets.dat');
    Clean := clnfiles(DataDir, 'secrets.*.tmp') and Clean;
    Clean := clnfiles(DataDir, 'config.toml') and Clean;
    Clean := clnfiles(DataDir, 'config.*.tmp') and Clean;
    Clean := clnfiles(DataDir, 'library.db') and Clean;
    Clean := clnfiles(DataDir, 'library.db-wal') and Clean;
    Clean := clnfiles(DataDir, 'library.db-shm') and Clean;
    Clean := clnfiles(DataDir, 'library.db-journal') and Clean;
    ArtworkDir := AddBackslash(DataDir) + 'artwork';
    if linkdir(ArtworkDir) then
      Clean := False
    else begin
      Clean := clnfiles(ArtworkDir, 'kodog-art-*.bin') and Clean;
      Clean := clnfiles(ArtworkDir, 'kodog-art-*.tmp') and Clean;
      RemoveDir(ArtworkDir);
    end;
    RemoveDir(DataDir);
  end;
  if not Clean then
    MsgBox(FmtMessage(CustomMessage('CleanupFailed'), [DataDir]), mbError, MB_OK);
end;
