; Risen - instalator v2.4 (pobiera mody ze zrodel, opcje ulepszen, polski dubbing AI)
; Kompilacja: iscc installer.iss
; Wymaga Inno Setup 7 (funkcje pobierania i rozpakowywania archiwow).

[Setup]
AppName=Risen - pakiet PL, grafika Ultra, UI i 3440x1440
AppVersion=2.4
AppVerName=Risen - pakiet v2.4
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
Source: "{tmp}\risen-enhanced-graphics.zip"; DestDir: "{app}\bin"; Flags: external extractarchive recursesubdirs ignoreversion; Check: WantsRvk
Source: "{tmp}\RisenFontScale.zip"; DestDir: "{app}\bin"; Flags: external extractarchive recursesubdirs ignoreversion; Check: WantsFonts
Source: "{tmp}\Ultimate-ASI-Loader-NoPDB_x64.zip"; DestDir: "{app}\bin"; Flags: external extractarchive recursesubdirs ignoreversion; Check: WantsFonts
; --- pliki instalatora ---
Source: "files\ConfigLocal.xml"; DestDir: "{app}\data\ini"; Flags: ignoreversion
Source: "files\settings.toml"; DestDir: "{app}\bin\rvk"; Flags: ignoreversion; Check: WantsRvk
Source: "files\RisenFontScale.ini"; DestDir: "{app}\bin"; Flags: ignoreversion; Check: WantsFonts
Source: "files\RisenLabelFix.asi"; DestDir: "{app}\bin"; Flags: ignoreversion; Check: WantsWide
Source: "label-mod\RisenLabelFix.ini"; DestDir: "{app}\bin"; Flags: ignoreversion; Check: WantsWide
Source: "files\ConfigUser.xml"; DestDir: "{tmp}"; Flags: dontcopy nocompression
Source: "files\MegaGet.exe"; DestDir: "{tmp}"; Flags: dontcopy nocompression
Source: "files\INFO.txt"; DestDir: "{app}"; DestName: "Risen_pakiet_INFO.txt"; Flags: ignoreversion

[UninstallDelete]
Type: filesandordirs; Name: "{app}\bin\rvk"
Type: files; Name: "{app}\bin\d3d9.dll"
Type: files; Name: "{app}\bin\dinput8.dll"
Type: files; Name: "{app}\bin\RisenFontScale.asi"
Type: files; Name: "{app}\bin\RisenFontScale.ini"
Type: files; Name: "{app}\bin\RisenLabelFix.asi"
Type: files; Name: "{app}\bin\RisenLabelFix.ini"
Type: files; Name: "{app}\data\compiled\strings.p00"
Type: files; Name: "{app}\data\compiled\speech_english.p00"
Type: files; Name: "{app}\data\compiled\polski_dubbing_wylaczony.txt"

[Code]
const
  UrlRvk  = 'https://github.com/kirides/rvk/releases/download/nightly/risen-enhanced-graphics.zip';
  UrlFont = 'https://github.com/Kanadeforever/GameFixMods/releases/download/Risen/RisenFontScale.zip';
  UrlAsi  = 'https://github.com/ThirteenAG/Ultimate-ASI-Loader/releases/download/v10.1.4/Ultimate-ASI-Loader-NoPDB_x64.zip';
  DubStringsHandle = 'N6EGlDZb';
  DubStringsKey    = 'b638d99ccf245aa5d7ea765e5e821466';
  DubStringsNonce  = '1c1e86c03379dc40';
  DubStringsSize   = '5488461';
  DubSpeechHandle  = '12tgVKTC';
  DubSpeechKey     = 'c8a6e6859cf90ead17f8e69eaacb2b9f';
  DubSpeechNonce   = '84ac57c6cc8afbb8';
  DubSpeechSize    = '470348001';

var
  DownloadPage: TDownloadWizardPage;
  PageOptions: TInputOptionWizardPage;
  PageFov: TInputOptionWizardPage;
  OptRvk, OptSharp, OptFonts, OptWide, OptDub: Boolean;
  OptFov: Integer;
  StateRead: Boolean;

function WantsRvk: Boolean;
begin
  Result := OptRvk;
end;

function WantsFonts: Boolean;
begin
  Result := OptFonts;
end;

function WantsWide: Boolean;
begin
  Result := OptWide;
end;

function ReplaceStr(const S, FromStr, ToStr: AnsiString): AnsiString;
var
  P: Integer;
begin
  Result := S;
  P := Pos(FromStr, Result);
  if P > 0 then
    Result := Copy(Result, 1, P - 1) + ToStr + Copy(Result, P + Length(FromStr), Length(Result));
end;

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
  S, Audio, Timer: AnsiString;
begin
  P := ExpandConstant('{localappdata}\Risen\ConfigUser.xml');
  if not FileExists(P) then
  begin
    ForceDirectories(ExtractFileDir(P));
    ExtractTemporaryFile('ConfigUser.xml');
    CopyFile(ExpandConstant('{tmp}\ConfigUser.xml'), P, False);
  end;
  if LoadStringFromFile(P, S) then
  begin
    S := SetTagValue(S, 'Window', 'Right', '3440');
    S := SetTagValue(S, 'Window', 'Bottom', '1440');
    S := SetTagValue(S, 'Window', 'RefreshRate', '180');
    S := SetTagValue(S, 'Window', 'FoV', IntToStr(OptFov) + '.000000');
    // V-Sync i limit 60 FPS: bez tego gra przy 180 Hz ma drgajacy obraz
    // (trawa ciemnieje w ruchu, kamera podskakuje przy chodzeniu).
    S := SetTagValue(S, 'Window', 'Vsync', 'true');
    // Risen 2023 ma domyslnie ciche audio (skala 0-1000, Master 255).
    // Jesli gra nie zapisala wlasnego <Audio>, dopisujemy glosne ustawienia.
    if Pos('<Audio', S) = 0 then
    begin
      Audio := #13#10 + #9#9 + '<Audio' + #13#10 + #9#9#9 + 'UseHardwareSounds="true"' + #13#10 + #9#9#9 + '>' + #13#10 + #9#9#9 + '<Volume' + #13#10 + #9#9#9#9 + 'Ambient="500"' + #13#10 + #9#9#9#9 + 'Effect="600"' + #13#10 + #9#9#9#9 + 'Master="765"' + #13#10 + #9#9#9#9 + 'Music="500"' + #13#10 + #9#9#9#9 + 'Speech="765"' + #13#10 + #9#9#9#9 + '>' + #13#10 + #9#9#9 + '</Volume>' + #13#10 + #9#9 + '</Audio>' + #13#10 + #9;
      S := ReplaceStr(S, #9 + '</Engine>', Audio + '</Engine>');
      if Pos('<Audio', S) = 0 then
        S := ReplaceStr(S, '</Engine>', Audio + '</Engine>');
    end;
    // Risen nie ma w ConfigUser.xml bloku <Timer>, wiec dopisujemy go.
    if Pos('<Timer', S) = 0 then
    begin
      Timer := #13#10 + #9#9 + '<Timer' + #13#10 + #9#9#9 + 'AverageFPS="30.000000"' + #13#10 + #9#9#9 + 'FixedFPS="-1.000000"' + #13#10 + #9#9#9 + 'MaxFPS="60.000000"' + #13#10 + #9#9#9 + 'MinFPS="10.000000"' + #13#10 + #9#9#9 + '>' + #13#10 + #9#9 + '</Timer>' + #13#10 + #9;
      S := ReplaceStr(S, #9 + '</Engine>', Timer + '</Engine>');
      if Pos('<Timer', S) = 0 then
        S := ReplaceStr(S, '</Engine>', Timer + '</Engine>');
    end
    else
      S := SetTagValue(S, 'Timer', 'MaxFPS', '60.000000');
    SaveStringToFile(P, S, False);
  end;
end;

procedure PatchAspectFile(const FileName: String; const Val: String);
var
  S: AnsiString;
begin
  if LoadStringFromFile(FileName, S) then
  begin
    S := SetTagValue(S, 'Aspect16x9', 'VirtalWidth', Val);
    S := SetTagValue(S, 'Aspect4x3', 'VirtalWidth', Val);
    SaveStringToFile(FileName, S, False);
  end;
end;

procedure PatchWide;
var
  Asp, IniDir: String;
begin
  if OptWide then
    Asp := '1835'
  else
    Asp := '1365';
  IniDir := ExpandConstant('{app}\data\ini\');
  PatchAspectFile(IniDir + 'ConfigDefault.xml', Asp);
  PatchAspectFile(IniDir + 'ConfigDefaultNew.xml', Asp);
  PatchAspectFile(IniDir + 'ConfigLocal.xml', Asp);
end;

procedure PatchSharpness;
var
  P: String;
  S: AnsiString;
begin
  if not OptRvk then Exit;
  P := ExpandConstant('{app}\bin\rvk\settings.toml');
  if LoadStringFromFile(P, S) then
  begin
    if OptSharp then
      S := ReplaceStr(S, 'mode = "quality"', 'mode = "native_aa"')
    else
      S := ReplaceStr(S, 'mode = "native_aa"', 'mode = "quality"');
    SaveStringToFile(P, S, False);
  end;
end;

procedure InstallPolishDub;
var
  Helper, Base, Args: String;
  ResultCode: Integer;
  ShowCmd: Integer;
  Failed: Boolean;
begin
  if not OptDub then Exit;
  Helper := ExpandConstant('{tmp}\MegaGet.exe');
  ExtractTemporaryFile('MegaGet.exe');
  Base := ExpandConstant('{app}\data\compiled\');
  ForceDirectories(Base);
  Failed := False;
  if WizardSilent then
    ShowCmd := SW_HIDE
  else
    ShowCmd := SW_SHOW;

  WizardForm.StatusLabel.Caption := 'Polski dubbing (AI): pobieranie ok. 455 MB...';
  Args := DubStringsHandle + ' ' + DubStringsKey + ' ' + DubStringsNonce + ' ' + DubStringsSize + ' "' + Base + 'strings.p00"';
  if WizardSilent then Args := Args + ' --quiet';
  if not Exec(Helper, Args, Base, ShowCmd, ewWaitUntilTerminated, ResultCode) or (ResultCode <> 0) then
    Failed := True;

  if not Failed then
  begin
    Args := DubSpeechHandle + ' ' + DubSpeechKey + ' ' + DubSpeechNonce + ' ' + DubSpeechSize + ' "' + Base + 'speech_english.p00"';
    if WizardSilent then Args := Args + ' --quiet';
    if not Exec(Helper, Args, Base, ShowCmd, ewWaitUntilTerminated, ResultCode) or (ResultCode <> 0) then
      Failed := True;
  end;

  if Failed then
  begin
    DeleteFile(Base + 'strings.p00');
    DeleteFile(Base + 'speech_english.p00');
    SuppressibleMsgBox('Nie udalo sie pobrac polskiego dubbingu (AI).' + #13#10 +
      'Sprawdz internet i uruchom instalator ponownie (opcja zostanie zaznaczona).' + #13#10 +
      'Reszta pakietu zostala zainstalowana.', mbError, MB_OK, IDOK);
  end;
end;

procedure ApplyChoices;
var
  Bin, RvkDir: String;
begin
  Bin := ExpandConstant('{app}\bin\');
  RvkDir := Bin + 'rvk\';
  if not OptDub then
  begin
    DeleteFile(ExpandConstant('{app}\data\compiled\strings.p00'));
    DeleteFile(ExpandConstant('{app}\data\compiled\speech_english.p00'));
    SaveStringToFile(ExpandConstant('{app}\data\compiled\polski_dubbing_wylaczony.txt'), 'off', False);
  end
  else
    DeleteFile(ExpandConstant('{app}\data\compiled\polski_dubbing_wylaczony.txt'));
  if not OptRvk then
  begin
    DeleteFile(Bin + 'd3d9.dll');
    DelTree(RvkDir, True, True, True);
  end;
  if not OptFonts then
  begin
    DeleteFile(Bin + 'RisenFontScale.asi');
    DeleteFile(Bin + 'RisenFontScale.ini');
    DeleteFile(Bin + 'dinput8.dll');
  end;
  if not OptWide then
  begin
    DeleteFile(Bin + 'RisenLabelFix.asi');
    DeleteFile(Bin + 'RisenLabelFix.ini');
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

procedure ReadCurrentState;
var
  S: AnsiString;
  AppDir: String;
begin
  if StateRead then Exit;
  StateRead := True;
  AppDir := ExpandConstant('{app}\');
  // Stan czytamy tylko gdy pakiet byl juz instalowany. Swieza gra = domyslne opcje (wszystko wlaczone).
  if not (FileExists(AppDir + 'data\ini\ConfigLocal.xml.bak') or FileExists(AppDir + 'bin\d3d9.dll') or
          FileExists(AppDir + 'bin\RisenFontScale.asi')) then Exit;
  if not FileExists(AppDir + 'bin\d3d9.dll') then
    PageOptions.Values[0] := False;
  if LoadStringFromFile(ExpandConstant('{app}\bin\rvk\settings.toml'), S) then
  begin
    if Pos('mode = "native_aa"', S) > 0 then
      PageOptions.Values[1] := True;
  end;
  if not FileExists(ExpandConstant('{app}\bin\RisenFontScale.asi')) then
    PageOptions.Values[2] := False;
  if LoadStringFromFile(ExpandConstant('{app}\data\ini\ConfigDefault.xml'), S) then
  begin
    if Pos('VirtalWidth="1835"', S) = 0 then
      PageOptions.Values[3] := False;
  end;
  // Dubbing: domyslnie wlaczony; wylaczony tylko gdy uzytkownik sam go wylaczyl (plik-znacznik).
  if FileExists(AppDir + 'data\compiled\polski_dubbing_wylaczony.txt') then
    PageOptions.Values[4] := False;
  if LoadStringFromFile(ExpandConstant('{localappdata}\Risen\ConfigUser.xml'), S) then
  begin
    if Pos('FoV="75', S) > 0 then
      PageFov.SelectedValueIndex := 1
    else if Pos('FoV="60', S) > 0 then
      PageFov.SelectedValueIndex := 2
    else
      PageFov.SelectedValueIndex := 0;
  end;
end;

procedure InitializeWizard;
begin
  DownloadPage := CreateDownloadPage(SetupMessage(msgWizardPreparing),
    'Instalator pobiera mody graficzne ze zrodel (GitHub).', nil);
  DownloadPage.ShowBaseNameInsteadOfUrl := True;

  OptRvk := True;
  OptSharp := False;
  OptFonts := True;
  OptWide := True;
  OptDub := True;
  OptFov := 65;
  StateRead := False;

  PageOptions := CreateInputOptionPage(wpSelectDir, 'Ulepszenia',
    'Wybierz, co ma byc wlaczone.',
    'Odznacz to, czego nie chcesz. Przy ponownym uruchomieniu instalatora zobaczysz obecne ustawienia i mozesz je zmienic bez deinstalacji.',
    False, False);
  PageOptions.Add('Mod graficzny rvk (Vulkan, lepsza woda, cienie, swiatlo, ray tracing)');
  PageOptions.Add('Ostry obraz: FSR Native AA w pelnej rozdzielczosci (wolniej, ok. 20 FPS)');
  PageOptions.Add('Wieksze, czytelniejsze czcionki interfejsu (RisenFontScale)');
  PageOptions.Add('Poprawka 21:9: HUD i proporcje na 3440x1440');
  PageOptions.Add('Polski dubbing (AI): polskie glosy postaci (pobiera ok. 455 MB)');
  PageOptions.Values[0] := True;
  PageOptions.Values[1] := False;
  PageOptions.Values[2] := True;
  PageOptions.Values[3] := True;
  PageOptions.Values[4] := True;

  PageFov := CreateInputOptionPage(PageOptions.ID, 'Kadr (FOV)',
    'Szerokosc widzenia na monitorze 21:9.',
    'Na 3440x1440 domyslny FOV 75 daje bardzo szeroki kadr i rozciagniete brzegi. 65 wyglada naturalnie, 60 to waski kadr.',
    True, False);
  PageFov.Add('65 stopni - 21:9 (zalecane)');
  PageFov.Add('75 stopni - oryginalny (bardzo szeroki)');
  PageFov.Add('60 stopni - waski');
  PageFov.SelectedValueIndex := 0;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = PageOptions.ID then
    ReadCurrentState;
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
  else if CurPageID = PageOptions.ID then
  begin
    OptRvk := PageOptions.Values[0];
    OptSharp := PageOptions.Values[1];
    OptFonts := PageOptions.Values[2];
    OptWide := PageOptions.Values[3];
    OptDub := PageOptions.Values[4];
  end
  else if CurPageID = PageFov.ID then
  begin
    case PageFov.SelectedValueIndex of
      1: OptFov := 75;
      2: OptFov := 60;
    else
      OptFov := 65;
    end;
  end
  else if CurPageID = wpReady then
  begin
    if not (OptRvk or OptFonts) then Exit;
    DownloadPage.Clear;
    if OptRvk then
      DownloadPage.Add(UrlRvk, 'risen-enhanced-graphics.zip', '');
    if OptFonts then
    begin
      DownloadPage.Add(UrlFont, 'RisenFontScale.zip', '');
      DownloadPage.Add(UrlAsi, 'Ultimate-ASI-Loader-NoPDB_x64.zip', '');
    end;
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
    PatchWide;
    PatchSharpness;
    InstallPolishDub;
    ApplyChoices;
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
