; Risen - instalator v2 (pobiera mody ze zrodel)
; Kompilacja: iscc installer.iss
; Wymaga Inno Setup 7 (funkcje pobierania i rozpakowywania archiwow).

[Setup]
AppName=Risen - pakiet PL, grafika Ultra, UI i 3440x1440
AppVersion=2.0
AppVerName=Risen - pakiet v2.0
AppPublisher=MaciekGos
DefaultDirName={autopf32}\Steam\steamapps\common\Risen
DefaultGroupName=Risen pakiet
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=dist
OutputBaseFilename=Risen_Instalator_v2
SetupIconFile=files\installer.ico
UninstallDisplayIcon={app}\bin\Risen.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern dynamic
ShowLanguageDialog=no
UsePreviousAppDir=yes
ArchiveExtraction=auto

[Languages]
Name: "polish"; MessagesFile: "compiler:Languages\Polish.isl"

[Files]
; --- pobierane ze zrodel (do {tmp}) ---
Source: "{tmp}\risen-enhanced-graphics.zip"; DestDir: "{app}\bin"; Flags: external extractarchive recursesubdirs ignoreversion
Source: "{tmp}\RisenFontScale.zip"; DestDir: "{app}\bin"; Flags: external extractarchive recursesubdirs ignoreversion
Source: "{tmp}\Ultimate-ASI-Loader-NoPDB_x64.zip"; DestDir: "{app}\bin"; Flags: external extractarchive recursesubdirs ignoreversion
; --- pliki instalatora (nadpisuja ustawienia domyslne) ---
Source: "files\ConfigLocal.xml"; DestDir: "{app}\data\ini"; Flags: ignoreversion
Source: "files\settings.toml"; DestDir: "{app}\bin\rvk"; Flags: ignoreversion
Source: "files\RisenFontScale.ini"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "files\ConfigUser.xml"; DestDir: "{tmp}"; Flags: dontcopy nocompression
Source: "files\INFO.txt"; DestDir: "{app}"; DestName: "Risen_pakiet_INFO.txt"; Flags: ignoreversion

[UninstallDelete]
Type: filesandordirs; Name: "{app}\bin\rvk"
Type: files; Name: "{app}\bin\d3d9.dll"
Type: files; Name: "{app}\bin\dinput8.dll"
Type: files; Name: "{app}\bin\RisenFontScale.asi"
Type: files; Name: "{app}\bin\RisenFontScale.ini"

[Code]
const
  UrlRvk  = 'https://github.com/kirides/rvk/releases/download/nightly/risen-enhanced-graphics.zip';
  UrlFont = 'https://github.com/Kanadeforever/GameFixMods/releases/download/Risen/RisenFontScale.zip';
  UrlAsi  = 'https://github.com/ThirteenAG/Ultimate-ASI-Loader/releases/download/v10.1.4/Ultimate-ASI-Loader-NoPDB_x64.zip';

var
  DownloadPage: TDownloadWizardPage;

function FileCopyNoOverwrite(const Src, Dst: String): Boolean;
begin
  Result := False;
  if FileExists(Src) and not FileExists(Dst) then
    Result := CopyFile(Src, Dst, False);
end;

function SetTagValue(S, Tag, Key, Val: AnsiString): AnsiString;
var
  P, Q, R, I: Integer;
  Blk, Pat, A, B: AnsiString;
begin
  Result := S;
  P := Pos('<' + Tag, S);
  if P = 0 then Exit;
  Q := Pos('>', Copy(S, P, Length(S)));
  if Q = 0 then Exit;
  Blk := Copy(S, P, Q);
  Pat := Key + '="';
  R := Pos(Pat, Blk);
  if R > 0 then
  begin
    A := Copy(Blk, 1, R + Length(Pat) - 1);
    B := Copy(Blk, R + Length(Pat), Length(Blk));
    I := Pos('"', B);
    if I > 0 then
      B := Copy(B, I, Length(B));
    Blk := A + Val + B;
  end
  else
    Blk := Copy(Blk, 1, Q - 1) + Key + '="' + Val + '"' + Copy(Blk, Q, Length(Blk));
  Result := Copy(S, 1, P - 1) + Blk + Copy(S, P + Q, Length(S));
end;

procedure PatchConfigUser;
var
  P: String;
  S: AnsiString;
begin
  P := ExpandConstant('{localappdata}\Risen\ConfigUser.xml');
  if not FileExists(P) then
  begin
    ForceDirectories(ExtractFileDir(P));
    ExtractTemporaryFile('ConfigUser.xml');
    CopyFile(ExpandConstant('{tmp}\ConfigUser.xml'), P, False);
  end
  else if LoadStringFromFile(P, S) then
  begin
    S := SetTagValue(S, 'Window', 'Right', '3440');
    S := SetTagValue(S, 'Window', 'Bottom', '1440');
    S := SetTagValue(S, 'Window', 'RefreshRate', '180');
    SaveStringToFile(P, S, False);
  end;
end;

procedure PatchAspectFile(const FileName: String);
var
  S: AnsiString;
begin
  if LoadStringFromFile(FileName, S) then
  begin
    S := SetTagValue(S, 'Aspect16x9', 'VirtalWidth', '1835');
    SaveStringToFile(FileName, S, False);
  end;
end;

procedure InstallVoicePacks;
var
  FR: TFindRec;
  Src, Dst: String;
begin
  if FindFirst(ExpandConstant('{src}\*.pak'), FR) then
  begin
    try
      repeat
        if (FR.Attributes and FILE_ATTRIBUTE_DIRECTORY) = 0 then
        begin
          Src := ExpandConstant('{src}\') + FR.Name;
          Dst := ExpandConstant('{app}\data\compiled\') + FR.Name;
          FileCopyNoOverwrite(Dst, Dst + '.bak');
          CopyFile(Src, Dst, True);
        end;
      until not FindNext(FR);
    finally
      FindClose(FR);
    end;
  end;
end;

procedure InitializeWizard;
begin
  DownloadPage := CreateDownloadPage(SetupMessage(msgWizardPreparing),
    'Instalator pobiera mody graficzne ze zrodel (GitHub).', nil);
  DownloadPage.ShowBaseNameInsteadOfUrl := True;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Error: String;
begin
  Result := True;
  if CurPageID = wpSelectDir then
  begin
    if not FileExists(ExpandConstant('{app}\bin\Risen.exe')) then
    begin
      MsgBox('W tym folderze nie ma gry Risen (brak pliku bin\Risen.exe).' + #13#10 +
             'Wybierz folder instalacji gry, np. ...\Steam\steamapps\common\Risen', mbError, MB_OK);
      Result := False;
    end;
  end
  else if CurPageID = wpReady then
  begin
    DownloadPage.Clear;
    DownloadPage.Add(UrlRvk,  'risen-enhanced-graphics.zip', '');
    DownloadPage.Add(UrlFont, 'RisenFontScale.zip', '');
    DownloadPage.Add(UrlAsi,  'Ultimate-ASI-Loader-NoPDB_x64.zip', '');
    DownloadPage.Show;
    try
      try
        DownloadPage.Download;
      except
        if DownloadPage.AbortedByUser then
          Log('Pobieranie przerwane przez uzytkownika.')
        else
        begin
          Error := Format('%s: %s', [DownloadPage.LastBaseNameOrUrl, GetExceptionMessage]);
          SuppressibleMsgBox('Nie udalo sie pobrac pliku.' + #13#10 + Error + #13#10 +
            'Sprawdz internet i sprobuj ponownie.', mbCriticalError, MB_OK, IDOK);
        end;
        Result := False;
      end;
    finally
      DownloadPage.Hide;
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  IniDir: String;
begin
  if CurStep = ssInstall then
  begin
    IniDir := ExpandConstant('{app}\data\ini\');
    FileCopyNoOverwrite(IniDir + 'ConfigLocal.xml', IniDir + 'ConfigLocal.xml.bak');
    FileCopyNoOverwrite(IniDir + 'ConfigDefault.xml', IniDir + 'ConfigDefault.xml.bak');
    FileCopyNoOverwrite(IniDir + 'ConfigDefaultNew.xml', IniDir + 'ConfigDefaultNew.xml.bak');
  end;
  if CurStep = ssPostInstall then
  begin
    PatchConfigUser;
    PatchAspectFile(ExpandConstant('{app}\data\ini\ConfigDefault.xml'));
    PatchAspectFile(ExpandConstant('{app}\data\ini\ConfigDefaultNew.xml'));
    InstallVoicePacks;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  IniDir: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    IniDir := ExpandConstant('{app}\data\ini\');
    if FileExists(IniDir + 'ConfigDefault.xml.bak') then CopyFile(IniDir + 'ConfigDefault.xml.bak', IniDir + 'ConfigDefault.xml', True);
    if FileExists(IniDir + 'ConfigDefaultNew.xml.bak') then CopyFile(IniDir + 'ConfigDefaultNew.xml.bak', IniDir + 'ConfigDefaultNew.xml', True);
    if FileExists(IniDir + 'ConfigLocal.xml.bak') then CopyFile(IniDir + 'ConfigLocal.xml.bak', IniDir + 'ConfigLocal.xml', True);
  end;
end;
