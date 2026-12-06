unit Blueprint.Desktop.Roles.Controller;

// Browse and edit state for the Roles screen. Permission choices come from the
// API; the view only renders and forwards events.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Api;

type
  TRolesController = class
  private
    FApi: TBlueprintApiClient;
    FEditingId: string;
    FEditingVersion: Integer;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TRoleRow>; out ATotal: Integer);
    function Validate(const ACode, ADisplayName: string;
      out AError: string): Boolean;
    function AvailablePermissions: TArray<string>;
    procedure BeginNew;
    procedure BeginEdit(const ARow: TRoleRow);
    procedure EndEdit;
    function IsNew: Boolean;
    function Save(const ACode, ADisplayName: string;
      const APermissions: TArray<string>): TRoleRow;
    procedure Remove(const ARow: TRoleRow);
    property EditingId: string read FEditingId;
    property EditingVersion: Integer read FEditingVersion;
  end;

implementation

constructor TRolesController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

procedure TRolesController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TRoleRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListRoles(ASearch, ASort, APage, APageSize, ATotal);
end;

function TRolesController.Validate(const ACode, ADisplayName: string;
  out AError: string): Boolean;
var
  I: Integer;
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

function TRolesController.AvailablePermissions: TArray<string>;
begin
  Result := FApi.Permissions;
end;

procedure TRolesController.BeginNew;
begin
  FEditingId := '';
  FEditingVersion := 0;
end;

procedure TRolesController.BeginEdit(const ARow: TRoleRow);
begin
  FEditingId := ARow.Id;
  FEditingVersion := ARow.Version;
end;

procedure TRolesController.EndEdit;
begin
  FEditingId := '';
  FEditingVersion := 0;
end;

function TRolesController.IsNew: Boolean;
begin
  Result := FEditingId = '';
end;

function TRolesController.Save(const ACode, ADisplayName: string;
  const APermissions: TArray<string>): TRoleRow;
begin
  if IsNew then
    Result := FApi.CreateRole(Trim(ACode), Trim(ADisplayName), APermissions)
  else
    Result := FApi.UpdateRole(FEditingId, Trim(ACode), Trim(ADisplayName),
      APermissions, FEditingVersion);
end;

procedure TRolesController.Remove(const ARow: TRoleRow);
begin
  FApi.DeleteRole(ARow.Id, ARow.Version);
end;

end.
