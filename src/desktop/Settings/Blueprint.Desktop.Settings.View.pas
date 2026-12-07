unit Blueprint.Desktop.Settings.View;

// Appearance settings: theme mode, palette and About information. Preferences
// are persisted per user by the API through TSettingsController.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  RhemaVCL.Controls, RhemaVCL.Theme,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Settings.Gateway,
  Blueprint.Desktop.Settings.Controller;

type
  TSettingsView = class(TBlueprintFrame)
    PageBody: TRhemCard;
    AppearanceCard: TRhemCard;
    BtnLight: TRhemButton;
    BtnDark: TRhemButton;
    LabelPalette: TLabel;
    PaletteBox: TComboBox;
    BtnSave: TRhemButton;
    Status: TRhemStatusIndicator;
    AboutCard: TRhemCard;
    AboutText: TLabel;
    procedure LightClick(Sender: TObject);
    procedure DarkClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
  private
    FController: TSettingsController;
    function ModeCode: string;
    function PaletteCode: string;
  protected
    procedure Start; override;
  public
    class function Descriptor: TScreenDescriptor; override;
    destructor Destroy; override;
  end;

implementation

uses
  Blueprint.Desktop.Core.NativeTheme;

{$R *.dfm}

const
  PaletteCodes: array[0..4] of string =
    ('sage-green', 'rhema-teal', 'ocean-blue', 'graphite', 'burgundy');
  PaletteNames: array[0..4] of string =
    ('Sage green', 'Rhema teal', 'Ocean blue', 'Graphite', 'Burgundy');

function PaletteDisplayName(const ACode: string): string;
var
  I: Integer;
begin
  for I := Low(PaletteCodes) to High(PaletteCodes) do
    if SameText(PaletteCodes[I], ACode) then Exit(PaletteNames[I]);
  Result := PaletteNames[0];
end;

class function TSettingsView.Descriptor: TScreenDescriptor;
begin
  Result := ScreenDescriptor('settings', 'Settings', 'settings', '');
end;

destructor TSettingsView.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TSettingsView.Start;
var
  Prefs: TPreferences;
  I: Integer;
begin
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TSettingsController.Create(
    TSettingsGateway.Create(Context.Connection));

  ThemeLabel(LabelPalette);
  ThemeLabel(AboutText);
  ThemeNative(PaletteBox, 'DarkMode_CFD');
  PaletteBox.Items.Clear;
  for I := Low(PaletteNames) to High(PaletteNames) do
    PaletteBox.Items.Add(PaletteNames[I]);

  Prefs.ThemeMode := 'light';
  Prefs.Palette := 'sage-green';
  try
    Prefs := FController.Load;
  except
    on E: Exception do
    begin
      Status.Tone := rtWarning;
      Status.Caption := 'Using defaults: ' + E.Message;
      Status.Visible := True;
    end;
  end;
  if Prefs.ThemeMode = 'dark' then
  begin
    BtnDark.Kind := bkPrimary;
    BtnLight.Kind := bkSecondary;
  end
  else
  begin
    BtnLight.Kind := bkPrimary;
    BtnDark.Kind := bkSecondary;
  end;
  I := PaletteBox.Items.IndexOf(PaletteDisplayName(Prefs.Palette));
  if I < 0 then I := 0;
  PaletteBox.ItemIndex := I;
end;

function TSettingsView.ModeCode: string;
begin
  if BtnDark.Kind = bkPrimary then Result := 'dark' else Result := 'light';
end;

function TSettingsView.PaletteCode: string;
begin
  if (PaletteBox.ItemIndex >= 0) and
     (PaletteBox.ItemIndex <= High(PaletteCodes)) then
    Result := PaletteCodes[PaletteBox.ItemIndex]
  else
    Result := 'sage-green';
end;

procedure TSettingsView.LightClick(Sender: TObject);
begin
  BtnLight.Kind := bkPrimary;
  BtnDark.Kind := bkSecondary;
end;

procedure TSettingsView.DarkClick(Sender: TObject);
begin
  BtnDark.Kind := bkPrimary;
  BtnLight.Kind := bkSecondary;
end;

procedure TSettingsView.SaveClick(Sender: TObject);
var
  Prefs: TPreferences;
begin
  try
    Prefs := FController.Save(ModeCode, PaletteCode);
    Status.Tone := rtSuccess;
    Status.Caption := 'Preferences saved (' + Prefs.ThemeMode + ', ' +
      Prefs.Palette + ').';
    Status.Visible := True;
  except
    on E: Exception do
    begin
      Status.Tone := rtDanger;
      Status.Caption := E.Message;
      Status.Visible := True;
      Exit;
    end;
  end;
  // The shell reapplies the persisted theme.
  if Assigned(Context.OnThemeChanged) then
    Context.OnThemeChanged(Self);
end;

end.
