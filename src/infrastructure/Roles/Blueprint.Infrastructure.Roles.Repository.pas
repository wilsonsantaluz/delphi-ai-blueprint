unit Blueprint.Infrastructure.Roles.Repository;

interface

uses
  FireDAC.Comp.Client,
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Infrastructure.Core.Repository;

type
  TRoleRepository = class(TSqlRepository, IRoleRepository)
  private
    function ReadRole(Q: TFDQuery): TRole;
    procedure SavePermissions(const Value: TRole);
  public
    function List(const Q: TPageQuery; out Total: Integer): TArray<TRole>;
    function Find(const Id: string; out Value: TRole): Boolean;
    procedure Insert(const Value: TRole);
    function Update(const Value: TRole; const Expected: Integer): Boolean;
    function Delete(const Id: string; const Expected: Integer): Boolean;
  end;

implementation

uses
  System.Generics.Collections,
  FireDAC.Stan.Param;

function TRoleRepository.ReadRole(Q: TFDQuery): TRole;
begin
  Result.Id := Q.FieldByName('ID').AsString; Result.Code := Q.FieldByName('CODE').AsString;
  Result.DisplayName := Q.FieldByName('DISPLAY_NAME').AsString; Result.Version := Q.FieldByName('VERSION').AsInteger;
  Result.Permissions := Strings('SELECT PERMISSION_CODE FROM ROLE_PERMISSIONS WHERE ROLE_ID = :id ORDER BY PERMISSION_CODE', Result.Id);
end;
function TRoleRepository.List(const Q: TPageQuery; out Total: Integer): TArray<TRole>;
var Data: TFDQuery; Items: TList<TRole>;
begin
  Data := Page('ROLE_DEFINITIONS', 'DISPLAY_NAME', 'ID',
    ['CODE', 'DISPLAY_NAME', 'VERSION'], Q, Total);
  Items := TList<TRole>.Create;
  try while not Data.Eof do begin Items.Add(ReadRole(Data)); Data.Next end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;
function TRoleRepository.Find(const Id: string; out Value: TRole): Boolean;
var Q: TFDQuery;
begin
  Q := Query('SELECT * FROM ROLE_DEFINITIONS WHERE ID = :id');
  try Q.ParamByName('id').AsString := Id; Q.Open; Result := not Q.Eof; if Result then Value := ReadRole(Q)
  finally Q.Free end;
end;
procedure TRoleRepository.SavePermissions(const Value: TRole);
var Q: TFDQuery; P: string;
begin
  ExecuteId('DELETE FROM ROLE_PERMISSIONS WHERE ROLE_ID = :id', Value.Id);
  Q := Query('INSERT INTO ROLE_PERMISSIONS (ROLE_ID, PERMISSION_CODE) VALUES (:id, :permission)');
  try for P in Value.Permissions do begin Q.ParamByName('id').AsString := Value.Id; Q.ParamByName('permission').AsString := P; Q.ExecSQL end
  finally Q.Free end;
end;
procedure TRoleRepository.Insert(const Value: TRole);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO ROLE_DEFINITIONS (ID, CODE, DISPLAY_NAME, VERSION) VALUES (:id, :code, :name, 1)');
  try Q.ParamByName('id').AsString := Value.Id; Q.ParamByName('code').AsString := Value.Code;
    Q.ParamByName('name').AsString := Value.DisplayName; Q.ExecSQL; SavePermissions(Value)
  finally Q.Free end;
end;
function TRoleRepository.Update(const Value: TRole; const Expected: Integer): Boolean;
var Q: TFDQuery;
begin
  Q := Query('UPDATE ROLE_DEFINITIONS SET CODE = :code, DISPLAY_NAME = :name, VERSION = VERSION + 1 WHERE ID = :id AND VERSION = :version');
  try Q.ParamByName('id').AsString := Value.Id; Q.ParamByName('code').AsString := Value.Code;
    Q.ParamByName('name').AsString := Value.DisplayName; Q.ParamByName('version').AsInteger := Expected;
    Q.ExecSQL; Result := Q.RowsAffected = 1; if Result then SavePermissions(Value)
  finally Q.Free end;
end;
function TRoleRepository.Delete(const Id: string; const Expected: Integer): Boolean;
var Q: TFDQuery; Value: TRole;
begin
  Result := Find(Id, Value) and (Value.Version = Expected); if not Result then Exit;
  // Assigned roles are protected by the FK; failure rolls back permission removal.
  ExecuteId('DELETE FROM ROLE_PERMISSIONS WHERE ROLE_ID = :id', Id);
  Q := Query('DELETE FROM ROLE_DEFINITIONS WHERE ID = :id AND VERSION = :version');
  try Q.ParamByName('id').AsString := Id; Q.ParamByName('version').AsInteger := Expected; Q.ExecSQL; Result := Q.RowsAffected = 1
  finally Q.Free end;
end;

end.
