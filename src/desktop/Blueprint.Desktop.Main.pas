unit Blueprint.Desktop.Main;

// Shell window. It owns the session, hosts one screen frame at a time under
// the content card and keeps menu visibility aligned with the permissions the
// API returned at sign-in. Each frame is passive and delegates to its own
// controller; the shell only navigates.

interface

uses
  Winapi.Messages, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,

  Blueprint.Desktop.Api, Blueprint.Desktop.Frame.Base,
  Blueprint.Desktop.Navigation, Blueprint.Desktop.Settings.Controller,
  RhemaVCL.Controls, RhemaVCL.Theme, RhemaVCL.Dialog;

const
  // Posted to the shell window instead of queuing a closure that captures
  // Self: a message to a destroyed window is discarded by Windows, whereas a
  // queued closure would run against a freed form.
  WM_APPLY_PREFERENCES = WM_APP + 1;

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
    FFrame: TBlueprintFrame;
    FTag: Integer;
    FThemeMode: string;
    FPalette: string;
    function HasPermission(const ACode: string): Boolean;
    function TagAllowed(const ATag: Integer): Boolean;
    function FirstAllowedTag: Integer;
    procedure ApplyTheme(const AThemeMode, APalette: string);
    procedure ApplyPersistedPreferences;
    procedure PreferencesSaved(Sender: TObject);
    procedure WMApplyPreferences(var AMessage: TMessage); message WM_APPLY_PREFERENCES;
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
  Winapi.Windows, System.SysUtils, Blueprint.Desktop.Login,
  Blueprint.Desktop.Customers.Frame, Blueprint.Desktop.Users.Frame,
  Blueprint.Desktop.Roles.Frame, Blueprint.Desktop.Audit.List,
  Blueprint.Desktop.Logs.List, Blueprint.Desktop.Dashboard.View,
  Blueprint.Desktop.Settings.View;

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

function CreateFrame(const ATag: Integer;
  const AOwner: TComponent): TBlueprintFrame;
begin
  case ATag of
    0: Result := TDashboardView.Create(AOwner);
    1: Result := TCustomersFrame.Create(AOwner);
    2: Result := TUsersFrame.Create(AOwner);
    3: Result := TRolesFrame.Create(AOwner);
    4: Result := TAuditList.Create(AOwner);
    5: Result := TLogsList.Create(AOwner);
  else
    Result := TSettingsView.Create(AOwner);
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
  // Frame first: its controller may still reference objects below.
  FreeAndNil(FFrame);
  FreeAndNil(FSettings);
  FreeAndNil(FController);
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
  FreeAndNil(FFrame);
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
var Mode: TRhemThemeMode;
begin
  FThemeMode := AThemeMode;
  FPalette := APalette;
  if SameText(AThemeMode, 'dark') then Mode := tmDark else Mode := tmLight;
  TRhemTheme.Configure(Mode, PaletteForCode(APalette));
  UserLabel.Font.Color := TRhemTheme.Tokens.TextMuted;
  if FFrame <> nil then OpenPage(FTag);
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
  // The settings view raised this from inside its own click handler; rebuild
  // the themed controls on the next message-loop turn.
  if HandleAllocated then
    PostMessage(Handle, WM_APPLY_PREFERENCES, 0, 0);
end;

procedure TBlueprintMainForm.WMApplyPreferences(var AMessage: TMessage);
begin
  ApplyPersistedPreferences;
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

  FreeAndNil(FFrame);
  FFrame := CreateFrame(ATag, ContentCard);
  FFrame.Parent := ContentCard;
  FFrame.Align := alClient;
  FFrame.Visible := True;
  FFrame.Bind(FApi, FSession);
  if FFrame is TSettingsView then
    TSettingsView(FFrame).OnPreferencesSaved := PreferencesSaved;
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
    'Dext REST API, Trysil repository layer, Firebird 5 Embedded and ' +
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
