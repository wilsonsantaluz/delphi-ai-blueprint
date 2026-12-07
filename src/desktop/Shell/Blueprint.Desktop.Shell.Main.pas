unit Blueprint.Desktop.Shell.Main;

// Shell window. It owns the hosted screen, keeps menu visibility aligned with
// the session's permissions and applies the persisted theme. Navigation is by
// route: each menu button in the DFM is a TBlueprintNavButton whose Route
// names a screen in the module registry. The shell never names a feature.

interface

uses
  Winapi.Messages, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  RhemaVCL.Controls, RhemaVCL.Theme, RhemaVCL.Dialog,
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Session,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Core.Modules,
  Blueprint.Desktop.Core.NavButton;

const
  // Posted to the shell window instead of queuing a closure that captures
  // Self: a message to a destroyed window is discarded by Windows, whereas a
  // queued closure would run against a freed form.
  WM_APPLY_THEME = WM_APP + 1;

type
  TBlueprintMainForm = class(TForm)
    Sidebar: TRhemCard;
    ContentCard: TRhemCard;
    MenuDashboard: TBlueprintNavButton;
    MenuCustomers: TBlueprintNavButton;
    MenuUsers: TBlueprintNavButton;
    MenuRoles: TBlueprintNavButton;
    MenuAudit: TBlueprintNavButton;
    MenuLogs: TBlueprintNavButton;
    MenuSettings: TBlueprintNavButton;
    MenuAbout: TRhemButton;
    ButtonLight: TRhemButton;
    ButtonDark: TRhemButton;
    ButtonLogout: TRhemButton;
    UserLabel: TLabel;
    ButtonCollapse: TRhemButton;
    procedure CollapseClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure NavigateClick(Sender: TObject);
    procedure LightClick(Sender: TObject);
    procedure DarkClick(Sender: TObject);
    procedure AboutClick(Sender: TObject);
    procedure LogoutClick(Sender: TObject);
  private
    FConnection: TApiConnection;
    FModules: TModuleRegistry;
    FSession: TSessionInfo;
    FFrame: TBlueprintFrame;
    FRoute: string;
    FThemeMode: string;
    FPalette: string;
    FCollapsed: Boolean;
    function RouteAllowed(const ARoute: string): Boolean;
    function FirstAllowedRoute: string;
    procedure ApplyMenuPermissions;
    procedure ApplyTheme(const AThemeMode, APalette: string);
    procedure ApplyPersistedTheme;
    procedure ThemeChanged(Sender: TObject);
    procedure WMApplyTheme(var AMessage: TMessage); message WM_APPLY_THEME;
    procedure OpenRoute(const ARoute: string);
    procedure SignOut;
  public
    // Everything is borrowed from the composition root, which outlives the form.
    procedure Configure(const AConnection: TApiConnection;
      const ASession: TSessionInfo; const AModules: TModuleRegistry);
    // Menu buttons in DFM order, for the shell and its tests.
    function NavButtons: TArray<TBlueprintNavButton>;
    // Narrows the menu to icons only, with the captions as hints.
    procedure SetSidebarCollapsed(const ACollapsed: Boolean);
    property SidebarCollapsed: Boolean read FCollapsed;
  end;

var
  BlueprintMainForm: TBlueprintMainForm;

implementation

{$R *.dfm}

uses
  Blueprint.Desktop.Core.NativeTheme,
  Winapi.Windows, System.SysUtils,
  Blueprint.Desktop.Shell.Login,
  Blueprint.Desktop.Shell.Session;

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
  FThemeMode := 'light';
  FPalette := 'sage-green';
  Color := TRhemTheme.Tokens.Background;
  ThemeLabel(UserLabel);
  TRhemTheme.Configure(tmLight, rpSageGreen);
end;

procedure TBlueprintMainForm.FormDestroy(Sender: TObject);
begin
  // The hosted screen is the only object the shell owns.
  FreeAndNil(FFrame);
end;

function TBlueprintMainForm.NavButtons: TArray<TBlueprintNavButton>;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to ComponentCount - 1 do
    if Components[I] is TBlueprintNavButton then
      Result := Result + [TBlueprintNavButton(Components[I])];
end;

procedure TBlueprintMainForm.SetSidebarCollapsed(const ACollapsed: Boolean);
const
  // Logical (96 DPI) positions, matching the DFM.
  ExpandedWidth = 220;
  CollapsedWidth = 68;
  ItemLeft = 12;
  ItemWidth = 195;
  HalfWidth = 94;
  DarkLeft = 112;
  ToggleLeft = 172;
  FooterTop = 548;
var
  I, Left, Width: Integer;
  Button: TRhemButton;
begin
  FCollapsed := ACollapsed;
  Sidebar.DisableAlign;
  try
    if ACollapsed then
    begin
      Sidebar.Width := ScaleValue(CollapsedWidth);
      Sidebar.Title := '';
      Sidebar.TitleIcon := '';
    end
    else
    begin
      Sidebar.Width := ScaleValue(ExpandedWidth);
      Sidebar.Title := 'Blueprint';
      Sidebar.TitleIcon := 'layers';
    end;
    UserLabel.Visible := not ACollapsed;

    for I := 0 to Sidebar.ControlCount - 1 do
    begin
      if not (Sidebar.Controls[I] is TRhemButton) then Continue;
      Button := TRhemButton(Sidebar.Controls[I]);
      if Button = ButtonCollapse then Continue;
      Button.IconOnly := ACollapsed;
      Button.Hint := Button.Caption;
      Button.ShowHint := ACollapsed;
      if ACollapsed then
      begin
        Width := Button.Height;
        Left := (Sidebar.Width - Width) div 2;
      end
      else
      begin
        Left := ScaleValue(ItemLeft);
        Width := ScaleValue(ItemWidth);
        if (Button = ButtonLight) or (Button = ButtonDark) then
          Width := ScaleValue(HalfWidth);
        if Button = ButtonDark then
          Left := ScaleValue(DarkLeft);
      end;
      Button.SetBounds(Left, Button.Top, Width, Button.Height);
    end;

    // The two theme buttons share a row only when there is room for it.
    if ACollapsed then
      ButtonLight.Top := ScaleValue(FooterTop - 44)
    else
      ButtonLight.Top := ScaleValue(FooterTop);

    if ACollapsed then
      ButtonCollapse.Left := (Sidebar.Width - ButtonCollapse.Width) div 2
    else
      ButtonCollapse.Left := ScaleValue(ToggleLeft);
  finally
    Sidebar.EnableAlign;
  end;
  Sidebar.Invalidate;
end;

procedure TBlueprintMainForm.CollapseClick(Sender: TObject);
begin
  SetSidebarCollapsed(not FCollapsed);
  if FCollapsed then ButtonCollapse.Hint := 'Expand menu'
  else ButtonCollapse.Hint := 'Collapse menu';
end;

function TBlueprintMainForm.RouteAllowed(const ARoute: string): Boolean;
var
  Entry: TScreenEntry;
begin
  Result := (FModules <> nil) and FModules.TryFind(ARoute, Entry) and
    FSession.HasPermission(Entry.Descriptor.Permission);
end;

function TBlueprintMainForm.FirstAllowedRoute: string;
var
  Entry: TScreenEntry;
begin
  for Entry in FModules.Screens do
    if FSession.HasPermission(Entry.Descriptor.Permission) then
      Exit(Entry.Descriptor.Route);
  Result := '';
end;

procedure TBlueprintMainForm.ApplyMenuPermissions;
var
  Button: TBlueprintNavButton;
begin
  // A button whose route is not registered stays hidden.
  for Button in NavButtons do
    Button.Visible := RouteAllowed(Button.Route);
end;

procedure TBlueprintMainForm.Configure(const AConnection: TApiConnection;
  const ASession: TSessionInfo; const AModules: TModuleRegistry);
begin
  FConnection := AConnection;
  FSession := ASession;
  FModules := AModules;
  FreeAndNil(FFrame);

  Caption := 'Delphi AI Blueprint - ' + FSession.DisplayName;
  UserLabel.Caption := FSession.DisplayName + sLineBreak + 'Signed in';
  UserLabel.Visible := True;
  ApplyMenuPermissions;

  FRoute := FirstAllowedRoute;
  ApplyPersistedTheme;
  if FFrame = nil then
    OpenRoute(FRoute);
end;

procedure TBlueprintMainForm.ApplyTheme(const AThemeMode, APalette: string);
var
  Mode: TRhemThemeMode;
begin
  FThemeMode := AThemeMode;
  FPalette := APalette;
  if SameText(AThemeMode, 'dark') then Mode := tmDark else Mode := tmLight;
  TRhemTheme.Configure(Mode, PaletteForCode(APalette));
  Color := TRhemTheme.Tokens.Background;
  ThemeLabel(UserLabel);
  // Themed controls are rebuilt by reopening the current screen.
  if FRoute <> '' then
    OpenRoute(FRoute);
end;

procedure TBlueprintMainForm.ApplyPersistedTheme;
var
  Store: IThemeStore;
  Mode, Palette: string;
begin
  Mode := FThemeMode;
  Palette := FPalette;
  if (FModules <> nil) and Assigned(FModules.ThemeStore) then
    try
      Store := FModules.ThemeStore(FConnection);
      if not Store.Load(Mode, Palette) then
      begin
        Mode := FThemeMode;
        Palette := FPalette;
      end;
    except
      // The theme is a convenience: a failure must not block the session.
      UserLabel.Caption := FSession.DisplayName + sLineBreak +
        'Preferences unavailable';
    end;
  ApplyTheme(Mode, Palette);
end;

procedure TBlueprintMainForm.ThemeChanged(Sender: TObject);
begin
  // Raised from inside the screen's own click handler; rebuild the themed
  // controls (and that screen) on the next message-loop turn.
  if HandleAllocated then
    PostMessage(Handle, WM_APPLY_THEME, 0, 0);
end;

procedure TBlueprintMainForm.WMApplyTheme(var AMessage: TMessage);
begin
  ApplyPersistedTheme;
end;

procedure TBlueprintMainForm.OpenRoute(const ARoute: string);
var
  Entry: TScreenEntry;
  Context: TScreenContext;
begin
  if not FModules.TryFind(ARoute, Entry) then
    Exit;
  FRoute := ARoute;
  ContentCard.Title := Entry.Descriptor.Title;
  ContentCard.TitleIcon := Entry.Descriptor.Icon;

  FreeAndNil(FFrame);
  FFrame := Entry.FrameClass.Create(ContentCard);
  FFrame.Parent := ContentCard;
  FFrame.Align := alClient;
  FFrame.Visible := True;
  Context.Connection := FConnection;
  Context.Session := FSession;
  Context.OnThemeChanged := ThemeChanged;
  FFrame.Bind(Context);
end;

procedure TBlueprintMainForm.NavigateClick(Sender: TObject);
var
  Route: string;
begin
  if not (Sender is TBlueprintNavButton) then
    Exit;
  Route := TBlueprintNavButton(Sender).Route;
  if not RouteAllowed(Route) then
  begin
    TRhemDialog.Warning('Access denied',
      'Your account does not have permission for this module.');
    Exit;
  end;
  OpenRoute(Route);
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
var
  Session: TSessionInfo;
  Gateway: ISessionGateway;
begin
  if not TRhemDialog.Confirm('Sign out',
    'End this session and return to the sign-in dialog?') then Exit;
  Gateway := TSessionGateway.Create(FConnection);
  try
    Gateway.SignOut;
  except
    // The local token is cleared even when the API is unreachable.
  end;
  FSession := Default(TSessionInfo);
  FreeAndNil(FFrame);
  FRoute := '';
  Hide;
  if ShowLoginDialog(FConnection, Session) then
  begin
    Configure(FConnection, Session, FModules);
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
