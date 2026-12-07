unit Blueprint.Desktop.Roles.Controller;

// Browse and edit state for the Roles screen. Permission choices come from the
// API catalog; API calls go through IRolesGateway (testable without HTTP).

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Roles.Gateway;

type
  TRolesController = class
  private
    FGateway: IRolesGateway;
    FEditingId: string;
    FEditingVersion: Integer;
  public
    constructor Create(const AGateway: IRolesGateway);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TRoleRow>;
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

constructor TRolesController.Create(const AGateway: IRolesGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Roles gateway is required.');
  FGateway := AGateway;
end;

function TRolesController.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TRoleRow>;
var
  I: Integer;
begin
  Result := FGateway.List(ARequest, ATotal);
  for I := 0 to High(Result) do
    Result[I].PermissionsText := string.Join(', ', Result[I].Permissions);
end;

function TRolesController.Validate(const ACode, ADisplayName: string;
  out AError: string): Boolean;
var
  I: Integer;
begin
  AError := '';
  if Trim(ACode) = '' then
    AError := 'Role code is required.'
  else if Trim(ADisplayName) = '' then
    AError := 'Display name is required.'
  else
    for I := 1 to Length(ACode) do
      if not CharInSet(ACode[I], ['a'..'z', '0'..'9', '.', '_', '-']) then
      begin
        AError := 'Use lowercase letters, digits, dot, dash or underscore in the code.';
        Break;
      end;
  Result := AError = '';
end;

function TRolesController.AvailablePermissions: TArray<string>;
begin
  Result := FGateway.PermissionCatalog;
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
  BeginNew;
end;

function TRolesController.IsNew: Boolean;
begin
  Result := FEditingId = '';
end;

function TRolesController.Save(const ACode, ADisplayName: string;
  const APermissions: TArray<string>): TRoleRow;
var
  Input: TRoleInput;
begin
  Input.Code := Trim(ACode);
  Input.DisplayName := Trim(ADisplayName);
  Input.Permissions := APermissions;
  if IsNew then
    Result := FGateway.Insert(Input)
  else
    Result := FGateway.Update(FEditingId, Input, FEditingVersion);
end;

procedure TRolesController.Remove(const ARow: TRoleRow);
begin
  FGateway.Delete(ARow.Id, ARow.Version);
end;

end.
