unit Blueprint.Desktop.Users.Controller;

// Browse and edit state for the Users screen. Role choices are loaded once per
// screen and reused to render the roles column, so a page reload costs one
// request. API calls go through IUsersGateway (testable without HTTP).

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Users.Gateway;

type
  TUsersController = class
  private
    FGateway: IUsersGateway;
    FRoles: TArray<TRoleOption>;
    FEditingId: string;
    FEditingVersion: Integer;
    function RolesText(const ARoleIds: TArray<string>): string;
  public
    constructor Create(const AGateway: IUsersGateway);
    // Loads the role choices; call again to refresh them.
    function LoadRoles: TArray<TRoleOption>;
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TUserRow>;
    function Validate(const AIsNew: Boolean; const ALogin, ADisplayName,
      APassword: string; out AError: string): Boolean;
    procedure BeginNew;
    procedure BeginEdit(const ARow: TUserRow);
    procedure EndEdit;
    function IsNew: Boolean;
    function Save(const ALogin, ADisplayName, APassword: string;
      const AActive: Boolean; const ARoleIds: TArray<string>): TUserRow;
    procedure Remove(const ARow: TUserRow);
    property Roles: TArray<TRoleOption> read FRoles;
    property EditingId: string read FEditingId;
    property EditingVersion: Integer read FEditingVersion;
  end;

implementation

constructor TUsersController.Create(const AGateway: IUsersGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Users gateway is required.');
  FGateway := AGateway;
end;

function TUsersController.LoadRoles: TArray<TRoleOption>;
begin
  FRoles := FGateway.RoleOptions;
  Result := FRoles;
end;

function TUsersController.RolesText(const ARoleIds: TArray<string>): string;
var
  RoleId: string;
  Role: TRoleOption;
begin
  Result := '';
  for RoleId in ARoleIds do
    for Role in FRoles do
      if SameText(Role.Id, RoleId) then
      begin
        if Result <> '' then
          Result := Result + ', ';
        Result := Result + Role.Code;
        Break;
      end;
end;

function TUsersController.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TUserRow>;
var
  I: Integer;
begin
  Result := FGateway.List(ARequest, ATotal);
  for I := 0 to High(Result) do
    Result[I].RolesText := RolesText(Result[I].RoleIds);
end;

function TUsersController.Validate(const AIsNew: Boolean; const ALogin,
  ADisplayName, APassword: string; out AError: string): Boolean;
begin
  AError := '';
  if Trim(ALogin) = '' then
    AError := 'Login is required.'
  else if Trim(ADisplayName) = '' then
    AError := 'Display name is required.'
  else if AIsNew and (Length(APassword) < 12) then
    AError := 'The password must have at least 12 characters.'
  else if (not AIsNew) and (APassword <> '') and (Length(APassword) < 12) then
    AError := 'The new password must have at least 12 characters.';
  Result := AError = '';
end;

procedure TUsersController.BeginNew;
begin
  FEditingId := '';
  FEditingVersion := 0;
end;

procedure TUsersController.BeginEdit(const ARow: TUserRow);
begin
  FEditingId := ARow.Id;
  FEditingVersion := ARow.Version;
end;

procedure TUsersController.EndEdit;
begin
  BeginNew;
end;

function TUsersController.IsNew: Boolean;
begin
  Result := FEditingId = '';
end;

function TUsersController.Save(const ALogin, ADisplayName, APassword: string;
  const AActive: Boolean; const ARoleIds: TArray<string>): TUserRow;
var
  Input: TUserInput;
begin
  Input.Login := Trim(ALogin);
  Input.DisplayName := Trim(ADisplayName);
  Input.Password := APassword;
  Input.Active := AActive;
  Input.RoleIds := ARoleIds;
  if IsNew then
    Result := FGateway.Insert(Input)
  else
    Result := FGateway.Update(FEditingId, Input, FEditingVersion);
end;

procedure TUsersController.Remove(const ARow: TUserRow);
begin
  FGateway.Delete(ARow.Id, ARow.Version);
end;

end.
