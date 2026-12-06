unit Blueprint.Desktop.Users.Controller;

// Browse and edit state for the Users screen. Role choices are loaded through
// the typed API; the view only renders the result.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Api;

type
  TUsersController = class
  private
    FApi: TBlueprintApiClient;
    FEditingId: string;
    FEditingVersion: Integer;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TAccountRow>; out ATotal: Integer);
    function Validate(const AIsNew: Boolean; const ALogin, ADisplayName,
      APassword: string; out AError: string): Boolean;
    function AllRoles: TArray<TRoleRow>;
    procedure BeginNew;
    procedure BeginEdit(const ARow: TAccountRow);
    procedure EndEdit;
    function IsNew: Boolean;
    function Save(const ALogin, ADisplayName, APassword: string;
      const AActive: Boolean; const ARoleIds: TArray<string>): TAccountRow;
    procedure Remove(const ARow: TAccountRow);
    property EditingId: string read FEditingId;
    property EditingVersion: Integer read FEditingVersion;
  end;

implementation

constructor TUsersController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

procedure TUsersController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TAccountRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListUsers(ASearch, ASort, APage, APageSize, ATotal);
end;

function TUsersController.Validate(const AIsNew: Boolean; const ALogin,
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

function TUsersController.AllRoles: TArray<TRoleRow>;
var
  Total: Integer;
begin
  Result := FApi.ListRoles('', 'code', 1, 200, Total);
end;

procedure TUsersController.BeginNew;
begin
  FEditingId := '';
  FEditingVersion := 0;
end;

procedure TUsersController.BeginEdit(const ARow: TAccountRow);
begin
  FEditingId := ARow.Id;
  FEditingVersion := ARow.Version;
end;

procedure TUsersController.EndEdit;
begin
  FEditingId := '';
  FEditingVersion := 0;
end;

function TUsersController.IsNew: Boolean;
begin
  Result := FEditingId = '';
end;

function TUsersController.Save(const ALogin, ADisplayName, APassword: string;
  const AActive: Boolean; const ARoleIds: TArray<string>): TAccountRow;
begin
  if IsNew then
    Result := FApi.CreateUser(Trim(ALogin), Trim(ADisplayName), APassword,
      AActive, ARoleIds)
  else
    Result := FApi.UpdateUser(FEditingId, Trim(ALogin), Trim(ADisplayName),
      APassword, AActive, ARoleIds, FEditingVersion);
end;

procedure TUsersController.Remove(const ARow: TAccountRow);
begin
  FApi.DeleteUser(ARow.Id, ARow.Version);
end;

end.
