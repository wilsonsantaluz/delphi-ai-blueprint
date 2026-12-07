unit Blueprint.Infrastructure.Users.Repository;

interface

uses
  FireDAC.Comp.Client,
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Users.Repository,
  Blueprint.Infrastructure.Core.Repository;

type
  TAccountRepository = class(TSqlRepository, IAccountRepository)
  private
    function ReadAccount(Q: TFDQuery): TAccount;
    procedure SaveRoles(const Value: TAccount);
  public
    function List(const Q: TPageQuery; out Total: Integer): TArray<TAccount>;
    function Find(const Id: string; out Value: TAccount): Boolean;
    function Credentials(const Login: string; out Account: TAccount; out Hash: string): Boolean;
    procedure Insert(const Value: TAccount; const Hash: string);
    function Update(const Value: TAccount; const Hash: string; const Expected: Integer): Boolean;
    function Delete(const Id: string; const Expected: Integer): Boolean;
    function Count: Integer;
    function Permissions(const UserId: string): TArray<string>;
  end;

implementation

uses
  System.Generics.Collections,
  FireDAC.Stan.Param;

function TAccountRepository.ReadAccount(Q: TFDQuery): TAccount;
begin
  Result.Id := Q.FieldByName('ID').AsString; Result.Login := Q.FieldByName('LOGIN').AsString;
  Result.DisplayName := Q.FieldByName('DISPLAY_NAME').AsString;
  Result.Active := Q.FieldByName('ACTIVE').AsInteger = 1; Result.Version := Q.FieldByName('VERSION').AsInteger;
  Result.RoleIds := Strings('SELECT ROLE_ID FROM USER_ROLE_LINKS WHERE USER_ID = :id ORDER BY ROLE_ID', Result.Id);
end;
function TAccountRepository.List(const Q: TPageQuery; out Total: Integer): TArray<TAccount>;
var Data: TFDQuery; Items: TList<TAccount>;
begin
  Data := Page('USER_ACCOUNTS', 'DISPLAY_NAME', 'ID',
    ['LOGIN', 'DISPLAY_NAME', 'ACTIVE', 'VERSION'], Q, Total);
  Items := TList<TAccount>.Create;
  try while not Data.Eof do begin Items.Add(ReadAccount(Data)); Data.Next end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;
function TAccountRepository.Find(const Id: string; out Value: TAccount): Boolean;
var Q: TFDQuery;
begin
  Q := Query('SELECT * FROM USER_ACCOUNTS WHERE ID = :id');
  try Q.ParamByName('id').AsString := Id; Q.Open; Result := not Q.Eof;
    if Result then Value := ReadAccount(Q)
  finally Q.Free end;
end;
function TAccountRepository.Credentials(const Login: string; out Account: TAccount; out Hash: string): Boolean;
var Q: TFDQuery;
begin
  Q := Query('SELECT * FROM USER_ACCOUNTS WHERE UPPER(LOGIN) = UPPER(:login)');
  try Q.ParamByName('login').AsString := Login; Q.Open; Result := not Q.Eof;
    if Result then begin Account := ReadAccount(Q); Hash := Q.FieldByName('PASSWORD_HASH').AsString end
  finally Q.Free end;
end;
procedure TAccountRepository.SaveRoles(const Value: TAccount);
var Q: TFDQuery; Id: string;
begin
  ExecuteId('DELETE FROM USER_ROLE_LINKS WHERE USER_ID = :id', Value.Id);
  Q := Query('INSERT INTO USER_ROLE_LINKS (USER_ID, ROLE_ID) VALUES (:id, :role)');
  try for Id in Value.RoleIds do begin Q.ParamByName('id').AsString := Value.Id; Q.ParamByName('role').AsString := Id; Q.ExecSQL end
  finally Q.Free end;
end;
procedure TAccountRepository.Insert(const Value: TAccount; const Hash: string);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO USER_ACCOUNTS (ID, LOGIN, DISPLAY_NAME, PASSWORD_HASH, ACTIVE, VERSION) VALUES (:id, :login, :name, :hash, :active, 1)');
  try
    Q.ParamByName('id').AsString := Value.Id; Q.ParamByName('login').AsString := Value.Login;
    Q.ParamByName('name').AsString := Value.DisplayName; Q.ParamByName('hash').AsString := Hash;
    Q.ParamByName('active').AsInteger := Ord(Value.Active); Q.ExecSQL;
    SaveRoles(Value);
  finally Q.Free end;
end;
function TAccountRepository.Update(const Value: TAccount; const Hash: string; const Expected: Integer): Boolean;
var Q: TFDQuery;
begin
  Q := Query('UPDATE USER_ACCOUNTS SET LOGIN = :login, DISPLAY_NAME = :name, ACTIVE = :active, PASSWORD_HASH = COALESCE(NULLIF(:hash, ''''), PASSWORD_HASH), VERSION = VERSION + 1 WHERE ID = :id AND VERSION = :version');
  try
    Q.ParamByName('id').AsString := Value.Id; Q.ParamByName('login').AsString := Value.Login;
    Q.ParamByName('name').AsString := Value.DisplayName; Q.ParamByName('hash').AsString := Hash;
    Q.ParamByName('active').AsInteger := Ord(Value.Active); Q.ParamByName('version').AsInteger := Expected;
    Q.ExecSQL; Result := Q.RowsAffected = 1; if Result then SaveRoles(Value);
  finally Q.Free end;
end;
function TAccountRepository.Delete(const Id: string; const Expected: Integer): Boolean;
var Q: TFDQuery; Value: TAccount;
begin
  Result := Find(Id, Value) and (Value.Version = Expected); if not Result then Exit;
  // Child removals remain inside the application's transaction and roll back on a race.
  ExecuteId('DELETE FROM AUTH_SESSIONS WHERE USER_ID = :id', Id);
  ExecuteId('DELETE FROM USER_ROLE_LINKS WHERE USER_ID = :id', Id);
  Q := Query('DELETE FROM USER_ACCOUNTS WHERE ID = :id AND VERSION = :version');
  try Q.ParamByName('id').AsString := Id; Q.ParamByName('version').AsInteger := Expected; Q.ExecSQL; Result := Q.RowsAffected = 1
  finally Q.Free end;
end;
function TAccountRepository.Count: Integer;
var Q: TFDQuery;
begin Q := Query('SELECT COUNT(*) AS N FROM USER_ACCOUNTS'); try Q.Open; Result := Q.FieldByName('N').AsInteger finally Q.Free end end;
function TAccountRepository.Permissions(const UserId: string): TArray<string>;
begin Result := Strings('SELECT DISTINCT P.PERMISSION_CODE FROM ROLE_PERMISSIONS P JOIN USER_ROLE_LINKS L ON L.ROLE_ID = P.ROLE_ID WHERE L.USER_ID = :id ORDER BY P.PERMISSION_CODE', UserId) end;

end.
