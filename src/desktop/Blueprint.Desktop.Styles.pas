unit Blueprint.Desktop.Styles;

// Locates and applies the Embarcadero VCL styles that the desktop offers as
// light and dark appearances. The .vsf files ship with the Delphi installation
// and are loaded from there at runtime; this repository never vendors them.
// When the installation is unavailable the caller falls back to Rhema tokens.

interface

type
  TBlueprintVclStyle = (bvsNone, bvsWindowsModern, bvsGlow);

// Looks in BLUEPRINT_STYLES_DIR first, then in the Delphi installation
// registered for BDS 37.0. Returns '' when the file cannot be found.
function FindBlueprintStyleFile(const AFileName: string): string;

// Loads the style on first use and activates it. Returns False when the style
// file is unavailable, so the caller can keep the Rhema light/dark fallback.
function ApplyBlueprintVclStyle(const AStyle: TBlueprintVclStyle): Boolean;

// Returns to the standard Windows style before a Rhema-only palette is used.
procedure RestoreBlueprintDefaultStyle;

implementation

uses
  System.SysUtils, System.Win.Registry, Winapi.Windows, Vcl.Themes;

const
  CWindowsModernFile = 'WindowsModern.vsf';
  CWindowsModernName = 'Windows Modern';
  CGlowFile = 'Glow.vsf';
  CGlowName = 'Glow';

var
  FLoadedStyleFile: string = '';

function StylesDirectory: string;
var
  Registry: TRegistry;
  RootDir: string;
begin
  Result := GetEnvironmentVariable('BLUEPRINT_STYLES_DIR');
  if Result <> '' then
  begin
    Result := IncludeTrailingPathDelimiter(Result);
    Exit;
  end;
  Result := '';
  Registry := TRegistry.Create(KEY_READ);
  try
    Registry.RootKey := HKEY_CURRENT_USER;
    if Registry.OpenKeyReadOnly('Software\Embarcadero\BDS\37.0') then
    begin
      RootDir := Registry.ReadString('RootDir');
      Registry.CloseKey;
      if RootDir <> '' then
        Result := IncludeTrailingPathDelimiter(RootDir) + 'Redist\styles\vcl\';
    end;
  finally
    Registry.Free;
  end;
end;

function FindBlueprintStyleFile(const AFileName: string): string;
var
  Directory: string;
begin
  Result := '';
  if (AFileName = '') or (ExtractFileName(AFileName) <> AFileName) then Exit;
  Directory := StylesDirectory;
  if Directory = '' then Exit;
  Result := Directory + AFileName;
  if not FileExists(Result) then Result := '';
end;

function StyleFileName(const AStyle: TBlueprintVclStyle): string;
begin
  case AStyle of
    bvsWindowsModern: Result := CWindowsModernFile;
    bvsGlow: Result := CGlowFile;
  else
    Result := '';
  end;
end;

function StyleName(const AStyle: TBlueprintVclStyle): string;
begin
  case AStyle of
    bvsWindowsModern: Result := CWindowsModernName;
    bvsGlow: Result := CGlowName;
  else
    Result := '';
  end;
end;

function ApplyBlueprintVclStyle(const AStyle: TBlueprintVclStyle): Boolean;
var
  FileName, Name: string;
begin
  Result := False;
  FileName := FindBlueprintStyleFile(StyleFileName(AStyle));
  if FileName = '' then Exit;
  Name := StyleName(AStyle);
  try
    if SameText(FileName, FLoadedStyleFile) then
      Result := TStyleManager.TrySetStyle(Name, False)
    else
    begin
      TStyleManager.SetStyle(TStyleManager.LoadFromFile(FileName));
      FLoadedStyleFile := FileName;
      Result := True;
    end;
  except
    Result := False;
  end;
end;

procedure RestoreBlueprintDefaultStyle;
begin
  if FLoadedStyleFile = '' then Exit;
  try
    TStyleManager.TrySetStyle('Windows', False);
  except
    // The default style is always present; ignore a host that refuses it.
  end;
  FLoadedStyleFile := '';
end;

end.
