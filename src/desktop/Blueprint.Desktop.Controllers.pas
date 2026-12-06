unit Blueprint.Desktop.Controllers;

// Screen controllers for the desktop application. They own the interaction
// flow between a screen and the HTTP API: validation, payload assembly and
// error translation. They know nothing about VCL or Rhema controls.

interface

uses
  System.SysUtils, Blueprint.Desktop.Api;

type
  TDashboardController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function Load: TDashboardStats;
  end;

  TCustomerController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function Validate(const AName, AEmail: string; out AError: string): Boolean;
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TCustomerRow>; out ATotal: Integer);
    function Save(const AId, AName, AEmail: string;
      const AVersion: Integer): TCustomerRow;
    procedure Remove(const AId: string; const AVersion: Integer);
  end;

  TUserController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function Validate(const AIsNew: Boolean; const ALogin, ADisplayName,
      APassword: string; out AError: string): Boolean;
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TAccountRow>; out ATotal: Integer);
    function Save(const AId, ALogin, ADisplayName, APassword: string;
      const AActive: Boolean; const ARoleIds: TArray<string>;
      const AVersion: Integer): TAccountRow;
    procedure Remove(const AId: string; const AVersion: Integer);
  end;

  TRoleController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function Validate(const ACode, ADisplayName: string;
      out AError: string): Boolean;
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TRoleRow>; out ATotal: Integer);
    function AllRoles: TArray<TRoleRow>;
    function AvailablePermissions: TArray<string>;
    function Save(const AId, ACode, ADisplayName: string;
      const APermissions: TArray<string>; const AVersion: Integer): TRoleRow;
    procedure Remove(const AId: string; const AVersion: Integer);
  end;

  TEventController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    procedure LoadAudit(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TEventRow>; out ATotal: Integer);
    procedure LoadLogs(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TLogRow>; out ATotal: Integer);
  end;

  TSettingsController = class
  private
    FApi: TBlueprintApiClient;
    FPreferences: TPreferences;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function Load: TPreferences;
    function Save(const AThemeMode, APalette: string): TPreferences;
    property Preferences: TPreferences read FPreferences;
  end;

implementation

{ TDashboardController }

constructor TDashboardController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

function TDashboardController.Load: TDashboardStats;
begin
  Result := FApi.Dashboard;
end;

{ TCustomerController }

constructor TCustomerController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

function TCustomerController.Validate(const AName, AEmail: string;
  out AError: string): Boolean;
begin
  AError := '';
  if Trim(AName) = '' then
  begin
    AError := 'Customer name is required.';
    Exit(False);
  end;
  if (Trim(AEmail) <> '') and (Pos('@', AEmail) = 0) then
  begin
    AError := 'Enter a valid e-mail address.';
    Exit(False);
  end;
  Result := True;
end;

procedure TCustomerController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TCustomerRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListCustomers(ASearch, ASort, APage, APageSize, ATotal);
end;

function TCustomerController.Save(const AId, AName, AEmail: string;
  const AVersion: Integer): TCustomerRow;
begin
  if AId = '' then
    Result := FApi.CreateCustomer(Trim(AName), Trim(AEmail))
  else
    Result := FApi.UpdateCustomer(AId, Trim(AName), Trim(AEmail), AVersion);
end;

procedure TCustomerController.Remove(const AId: string; const AVersion: Integer);
begin
  FApi.DeleteCustomer(AId, AVersion);
end;

{ TUserController }

constructor TUserController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

function TUserController.Validate(const AIsNew: Boolean; const ALogin,
  ADisplayName, APassword: string; out AError: string): Boolean;
begin
  AError := '';
  if Trim(ALogin) = '' then
  begin
    AError := 'Login is required.';
    Exit(False);
  end;
  if Trim(ADisplayName) = '' then
  begin
    AError := 'Display name is required.';
    Exit(False);
  end;
  if AIsNew and (Length(APassword) < 12) then
  begin
    AError := 'The password must have at least 12 characters.';
    Exit(False);
  end;
  if (not AIsNew) and (APassword <> '') and (Length(APassword) < 12) then
  begin
    AError := 'The new password must have at least 12 characters.';
    Exit(False);
  end;
  Result := True;
end;

procedure TUserController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TAccountRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListUsers(ASearch, ASort, APage, APageSize, ATotal);
end;

function TUserController.Save(const AId, ALogin, ADisplayName,
  APassword: string; const AActive: Boolean;
  const ARoleIds: TArray<string>; const AVersion: Integer): TAccountRow;
begin
  if AId = '' then
    Result := FApi.CreateUser(Trim(ALogin), Trim(ADisplayName), APassword,
      AActive, ARoleIds)
  else
    Result := FApi.UpdateUser(AId, Trim(ALogin), Trim(ADisplayName), APassword,
      AActive, ARoleIds, AVersion);
end;

procedure TUserController.Remove(const AId: string; const AVersion: Integer);
begin
  FApi.DeleteUser(AId, AVersion);
end;

{ TRoleController }

constructor TRoleController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

function TRoleController.Validate(const ACode, ADisplayName: string;
  out AError: string): Boolean;
var I: Integer;
begin
  AError := '';
  if Trim(ACode) = '' then
  begin
    AError := 'Role code is required.';
    Exit(False);
  end;
  if Trim(ADisplayName) = '' then
  begin
    AError := 'Display name is required.';
    Exit(False);
  end;
  for I := 1 to Length(ACode) do
    if not CharInSet(ACode[I], ['a'..'z', '0'..'9', '.', '_', '-']) then
    begin
      AError := 'Use lowercase letters, digits, dot, dash or underscore in the code.';
      Exit(False);
    end;
  Result := True;
end;

procedure TRoleController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TRoleRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListRoles(ASearch, ASort, APage, APageSize, ATotal);
end;

function TRoleController.AllRoles: TArray<TRoleRow>;
var Total: Integer;
begin
  // The API caps page_size at 100; one page covers every practical role list.
  Result := FApi.ListRoles('', 'code', 1, 100, Total);
end;

function TRoleController.AvailablePermissions: TArray<string>;
begin
  Result := FApi.Permissions;
end;

function TRoleController.Save(const AId, ACode, ADisplayName: string;
  const APermissions: TArray<string>; const AVersion: Integer): TRoleRow;
begin
  if AId = '' then
    Result := FApi.CreateRole(Trim(ACode), Trim(ADisplayName), APermissions)
  else
    Result := FApi.UpdateRole(AId, Trim(ACode), Trim(ADisplayName),
      APermissions, AVersion);
end;

procedure TRoleController.Remove(const AId: string; const AVersion: Integer);
begin
  FApi.DeleteRole(AId, AVersion);
end;

{ TEventController }

constructor TEventController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

procedure TEventController.LoadAudit(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TEventRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListAudit(ASearch, ASort, APage, APageSize, ATotal);
end;

procedure TEventController.LoadLogs(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TLogRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListLogs(ASearch, ASort, APage, APageSize, ATotal);
end;

{ TSettingsController }

constructor TSettingsController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
  FPreferences.ThemeMode := 'light';
  FPreferences.Palette := 'sage-green';
end;

function TSettingsController.Load: TPreferences;
begin
  FPreferences := FApi.GetPreferences;
  Result := FPreferences;
end;

function TSettingsController.Save(const AThemeMode,
  APalette: string): TPreferences;
begin
  FPreferences := FApi.SavePreferences(AThemeMode, APalette);
  Result := FPreferences;
end;

end.
