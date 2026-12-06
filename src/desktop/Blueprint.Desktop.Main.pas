unit Blueprint.Desktop.Main;

// Shell window. It owns the session, hosts one screen at a time under the
// content card and keeps menu visibility aligned with the permissions the API
// returned at sign-in.

interface

uses
  System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  RhemaVCL.Controls,
  Blueprint.Desktop.Api, Blueprint.Desktop.Controllers,
  Blueprint.Desktop.Navigation, Blueprint.Desktop.Screens;

type
  TBlueprintMainForm = class(TForm)
    Sidebar: TRhemCard;
    ContentCard: TRhemCard;
    MenuDashboard: TRhemButton;
    MenuCustomers: TRhemButton;
    MenuUsers: TRhemButton;
    MenuRoles: TRhemButton;
    MenuAudit: TRhemButton;
    MenuLogs: TRhemButton;
    MenuSettings: TRhemButton;
    MenuAbout: TRhemButton;
    ButtonLight: TRhemButton;
    ButtonDark: TRhemButton;
    ButtonLogout: TRhemButton;
    UserLabel: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure NavigateClick(Sender: TObject);
    procedure LightClick(Sender: TObject);
    procedure DarkClick(Sender: TObject);
    procedure AboutClick(Sender: TObject);
    procedure LogoutClick(Sender: TObject);
  private
    FApi: TBlueprintApiClient;
    FSession: TSessionInfo;
    FController: TBlueprintNavigationController;
    FSettings: TSettingsController;
    FScreen: TBlueprintScreen;
    FTag: Integer;
    FThemeMode: string;
    FPalette: string;
    function HasPermission(const ACode: string): Boolean;
    function TagAllowed(const ATag: Integer): Boolean;
    function FirstAllowedTag: Integer;
    procedure ApplyTheme(const AThemeMode, APalette: string);
    procedure ApplyPersistedPreferences;
    procedure PreferencesSaved(Sender: TObject);
    procedure OpenPage(const ATag: Integer);
    procedure SignOut;
  public
    procedure Configure(const AApi: TBlueprintApiClient;
      const ASession: TSessionInfo);
  end;

var
  BlueprintMainForm: TBlueprintMainForm;

implementation

{$R *.dfm}

uses
  System.SysUtils, RhemaVCL.Dialog, RhemaVCL.Theme, Blueprint.Desktop.Login,
  Blueprint.Desktop.Styles;

function PermissionForTag(const ATag: Integer): string;
begin
  case ATag of
    0: Result := 'dashboard.read';
    1: Result := 'customers.read';
    2: Result := 'users.manage';
    3: Result := 'roles.manage';
    4: Result := 'audit.read';
    5: Result := 'logs.read';
  else
    Result := '';
  end;
end;

function KindForTag(const ATag: Integer): TScreenKind;
begin
  case ATag of
    0: Result := skDashboard;
    1: Result := skCustomers;
    2: Result := skUsers;
    3: Result := skRoles;
    4: Result := skAudit;
    5: Result := skLogs;
  else
    Result := skSettings;
  end;
end;

function PaletteForCode(const ACode: string): TRhemPalette;
begin
  if SameText(ACode, 'rhema-teal') then Result := rpRhemaTeal
  else if SameText(ACode, 'ocean-blue') then Result := rpOceanBlue
  else if SameText(ACode, 'graphite') then Result := rpGraphite
  else if SameText(ACode, 'burgundy') then Result := rpBurgundy
  else if SameText(ACode, 'neutral') then Result := rpNeutral
  else Result := rpSageGreen;
end;

procedure TBlueprintMainForm.FormCreate(Sender: TObject);
begin
  FController := TBlueprintNavigationController.Create;
  FThemeMode := 'light';
  FPalette := 'sage-green';
  FTag := 0;
  UserLabel.Font.Color := TRhemTheme.Tokens.TextMuted;
  TRhemTheme.Configure(tmLight, rpSageGreen);
end;

procedure TBlueprintMainForm.FormDestroy(Sender: TObject);
begin
  FScreen.Free;
  FSettings.Free;
  FController.Free;
end;

function TBlueprintMainForm.HasPermission(const ACode: string): Boolean;
var Value: string;
begin
  Result := ACode = '';
  if Result then Exit;
  for Value in FSession.Permissions do
    if SameText(Value, ACode) then Exit(True);
  Result := False;
end;

function TBlueprintMainForm.TagAllowed(const ATag: Integer): Boolean;
begin
  Result := HasPermission(PermissionForTag(ATag));
end;

function TBlueprintMainForm.FirstAllowedTag: Integer;
var Tag: Integer;
begin
  for Tag := 0 to 5 do
    if TagAllowed(Tag) then Exit(Tag);
  Result := 6;
end;

procedure TBlueprintMainForm.Configure(const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo);
var Prefs: TPreferences;
begin
  FApi := AApi;
  FSession := ASession;
  FreeAndNil(FScreen);
  FreeAndNil(FSettings);
  FSettings := TSettingsController.Create(FApi);

  Caption := 'Delphi AI Blueprint - ' + FSession.DisplayName;
  UserLabel.Caption := FSession.DisplayName + sLineBreak + 'Signed in';
  UserLabel.Visible := True;

  MenuDashboard.Visible := TagAllowed(0);
  MenuCustomers.Visible := TagAllowed(1);
  MenuUsers.Visible := TagAllowed(2);
  MenuRoles.Visible := TagAllowed(3);
  MenuAudit.Visible := TagAllowed(4);
  MenuLogs.Visible := TagAllowed(5);
  MenuSettings.Visible := True;

  Prefs.ThemeMode := 'light';
  Prefs.Palette := 'sage-green';
  try
    Prefs := FSettings.Load;
  except
    on E: Exception do
      // Preferences are a convenience: a failure must not block the session.
      UserLabel.Caption := FSession.DisplayName + sLineBreak +
        'Preferences unavailable';
  end;

  FTag := FirstAllowedTag;
  ApplyTheme(Prefs.ThemeMode, Prefs.Palette);
  OpenPage(FTag);
end;

procedure TBlueprintMainForm.ApplyTheme(const AThemeMode,
  APalette: string);
var
  Mode: TRhemThemeMode;
begin
  FThemeMode := AThemeMode;
  FPalette := APalette;

  // Windows Modern drives the light reference appearance; Glow drives the
  // dark one. Rhema follows the active VCL style through tmVclStyle. When the
  // Delphi styles are not installed, the previous Rhema palettes still work.
  if SameText(APalette, 'windows-modern') then
  begin
    if ApplyBlueprintVclStyle(bvsWindowsModern) then Mode := tmVclStyle
    else Mode := tmLight;
  end
  else if SameText(APalette, 'glow') then
  begin
    if ApplyBlueprintVclStyle(bvsGlow) then Mode := tmVclStyle
    else Mode := tmDark;
  end
  else
  begin
    RestoreBlueprintDefaultStyle;
    if SameText(AThemeMode, 'dark') then Mode := tmDark else Mode := tmLight;
  end;

  TRhemTheme.Configure(Mode, PaletteForCode(APalette));
  UserLabel.Font.Color := TRhemTheme.Tokens.TextMuted;
  if FScreen <> nil then OpenPage(FTag);
end;

procedure TBlueprintMainForm.ApplyPersistedPreferences;
var Prefs: TPreferences;
begin
  if FSettings = nil then Exit;
  try
    Prefs := FSettings.Load;
  except
    Exit;
  end;
  ApplyTheme(Prefs.ThemeMode, Prefs.Palette);
end;

procedure TBlueprintMainForm.PreferencesSaved(Sender: TObject);
begin
  // The settings screen raised this from inside its own click handler; rebuild
  // the themed controls on the next message-loop turn.
  TThread.ForceQueue(nil, procedure
    begin
      ApplyPersistedPreferences;
    end);
end;

procedure TBlueprintMainForm.OpenPage(const ATag: Integer);
var Title, Icon: string;
begin
  if (ATag < 0) or (ATag > 6) then Exit;
  FTag := ATag;
  Title := FController.SelectPage(ATag);
  Icon := FController.CurrentIcon;
  ContentCard.Title := Title;
  ContentCard.TitleIcon := Icon;

  FreeAndNil(FScreen);
  FScreen := CreateScreen(KindForTag(ATag), ContentCard, FApi, FSession);
  FScreen.Align := alClient;
  FScreen.Visible := True;
  if FScreen is TSettingsScreen then
    TSettingsScreen(FScreen).OnPreferencesSaved := PreferencesSaved;
end;

procedure TBlueprintMainForm.NavigateClick(Sender: TObject);
var Tag: Integer;
begin
  if not (Sender is TRhemButton) then Exit;
  Tag := TRhemButton(Sender).Tag;
  if not TagAllowed(Tag) then
  begin
    TRhemDialog.Warning('Access denied',
      'Your account does not have permission for this module.');
    Exit;
  end;
  OpenPage(Tag);
end;

procedure TBlueprintMainForm.LightClick(Sender: TObject);
begin
  ApplyTheme('light', FPalette);
end;

procedure TBlueprintMainForm.DarkClick(Sender: TObject);
begin
  ApplyTheme('dark', FPalette);
end;

procedure TBlueprintMainForm.AboutClick(Sender: TObject);
begin
  TRhemDialog.Info('About Delphi AI Blueprint',
    'Delphi 13 Florence demonstration of a modular monolith:' + sLineBreak +
    'Horse REST API, Trysil repository layer, Firebird 5 Embedded and ' +
    'Rhema VCL desktop.' + sLineBreak + sLineBreak +
    'The desktop never opens a database connection. Authentication, ' +
    'scoped permissions, audit and technical logs are enforced by the API.');
end;

procedure TBlueprintMainForm.SignOut;
var Session: TSessionInfo;
begin
  if not TRhemDialog.Confirm('Sign out',
    'End this session and return to the sign-in dialog?') then Exit;
  try
    FApi.Logout;
  except
    // The local token is cleared even when the API is unreachable.
  end;
  FSession.Token := '';
  Hide;
  if ShowLoginDialog(FApi, Session) then
  begin
    Configure(FApi, Session);
    Show;
  end
  else
    Close;
end;

procedure TBlueprintMainForm.LogoutClick(Sender: TObject);
begin
  SignOut;
end;

end.
