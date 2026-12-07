unit Blueprint.Infrastructure.Management;
interface
uses
  System.SysUtils,
  FireDAC.Comp.Client,
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Core.Identity,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Domain.Audit.Events,
  Blueprint.Domain.Logs.SystemLog,
  Blueprint.Domain.Dashboard.Counts,
  Blueprint.Domain.Preferences.Repository,
  Blueprint.Infrastructure.Persistence;
type
  TScopedRepository = class(TInterfacedObject)
  protected
    FScope: TRequestPersistence;
    FKeep: IUnitOfWork;
    function Query(const Sql: string): TFDQuery;
    function Page(const TableName, SearchColumn, KeyColumn: string;
      const AllowedSort: array of string; const Request: TPageQuery;
      out Total: Integer): TFDQuery;
    function Strings(const Sql, Id: string): TArray<string>;
    procedure ExecuteId(const Sql, Id: string);
  public
    constructor Create(Scope: TRequestPersistence);
  end;
  TAccountRepository = class(TScopedRepository, IAccountRepository)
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
  TRoleRepository = class(TScopedRepository, IRoleRepository)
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
  TSessionRepository = class(TScopedRepository, ISessionRepository)
  public
    procedure Insert(const TokenHash, UserId: string; const ExpiresAt: TDateTime);
    function Find(const TokenHash: string; const NowUtc: TDateTime; out Identity: TIdentity): Boolean;
    procedure Revoke(const TokenHash: string);
    procedure RevokeUser(const UserId: string);
  end;
  TCustomerQueries = class(TScopedRepository, ICustomerQueries)
  public
    function List(const Q: TPageQuery; out Total: Integer): TArray<TCustomerSummary>;
  end;
  TAuditEventQueries = class(TScopedRepository, IAuditEventQueries)
  public
    function List(const Q: TPageQuery; out Total: Integer): TArray<TAuditEvent>;
  end;
  TSystemLogRepository = class(TScopedRepository, ISystemLogRepository)
  public
    procedure Write(const Level, EventName, MessageText: string);
    function List(const Q: TPageQuery; out Total: Integer): TArray<TSystemLog>;
  end;
  TDashboardQueries = class(TScopedRepository, IDashboardQueries)
  public
    function Counts: TDashboardCounts;
  end;
  TUserPreferencesRepository = class(TScopedRepository, IUserPreferencesRepository)
  public
    function Get(const UserId: string; out Value: TUserPreferences): Boolean;
    procedure Save(const UserId: string; const Value: TUserPreferences);
  end;
implementation
uses System.Generics.Collections, System.DateUtils, FireDAC.Stan.Param,
  Blueprint.Domain.Core.Errors;
constructor TScopedRepository.Create(Scope: TRequestPersistence);
begin inherited Create; FScope := Scope; FKeep := Scope end;
function TScopedRepository.Query(const Sql: string): TFDQuery;
begin Result := FScope.NewQuery(Sql) end;
// Maps an API sort token to a whitelisted column. Entries are either
// 'COLUMN' (same name on both sides) or 'api_field=COLUMN'. The column is
// taken from this list, never from the request, so it cannot inject SQL.
function SortColumnOf(const Request: TPageQuery; const AllowedSort: array of string;
  const DefaultColumn: string; out Descending: Boolean): string;
var Spec, Entry, FieldName, Column: string; I, P: Integer;
begin
  Descending := False;
  Spec := Trim(Request.Sort);
  if Spec = '' then Exit(DefaultColumn);
  if Spec[1] = '-' then
  begin
    Descending := True;
    Spec := Copy(Spec, 2, MaxInt);
  end;
  for I := Low(AllowedSort) to High(AllowedSort) do
  begin
    Entry := AllowedSort[I];
    P := Pos('=', Entry);
    if P = 0 then
    begin
      FieldName := Entry;
      Column := Entry;
    end
    else
    begin
      FieldName := Copy(Entry, 1, P - 1);
      Column := Copy(Entry, P + 1, MaxInt);
    end;
    if SameText(FieldName, Spec) then Exit(UpperCase(Column));
  end;
  raise EDomainValidation.Create('Unsupported sort field: ' + Spec + '.');
end;
function TScopedRepository.Page(const TableName, SearchColumn, KeyColumn: string;
  const AllowedSort: array of string; const Request: TPageQuery;
  out Total: Integer): TFDQuery;
var Q: TFDQuery; Direction, Column: string; Descending: Boolean;
begin
  Request.Validate;
  Q := Query('SELECT COUNT(*) AS N FROM ' + TableName + ' WHERE ' + SearchColumn + ' CONTAINING :search');
  try Q.ParamByName('search').AsString := Request.Search; Q.Open; Total := Q.FieldByName('N').AsInteger
  finally Q.Free end;
  Column := SortColumnOf(Request, AllowedSort, SearchColumn, Descending);
  Direction := ' ASC'; if Descending then Direction := ' DESC';
  // The key column breaks ties so rows never repeat or vanish across pages.
  Result := Query('SELECT * FROM ' + TableName + ' WHERE ' + SearchColumn + ' CONTAINING :search ORDER BY ' + Column + Direction + ', ' + KeyColumn + ' ASC ROWS :first TO :last');
  try
    Result.ParamByName('search').AsString := Request.Search;
    Result.ParamByName('first').AsInteger := (Request.Page - 1) * Request.PageSize + 1;
    Result.ParamByName('last').AsInteger := Request.Page * Request.PageSize;
    Result.Open;
  except Result.Free; raise end;
end;
function TScopedRepository.Strings(const Sql, Id: string): TArray<string>;
var Q: TFDQuery; Items: TList<string>;
begin
  Q := Query(Sql); Items := TList<string>.Create;
  try Q.ParamByName('id').AsString := Id; Q.Open;
    while not Q.Eof do begin Items.Add(Q.Fields[0].AsString); Q.Next end;
    Result := Items.ToArray;
  finally Items.Free; Q.Free end;
end;
procedure TScopedRepository.ExecuteId(const Sql, Id: string);
var Q: TFDQuery;
begin Q := Query(Sql); try Q.ParamByName('id').AsString := Id; Q.ExecSQL finally Q.Free end end;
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
procedure TSessionRepository.Insert(const TokenHash, UserId: string; const ExpiresAt: TDateTime);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO AUTH_SESSIONS (TOKEN_HASH, USER_ID, EXPIRES_AT) VALUES (:hash, :user, :expires)');
  try Q.ParamByName('hash').AsString := TokenHash; Q.ParamByName('user').AsString := UserId;
    Q.ParamByName('expires').AsDateTime := ExpiresAt; Q.ExecSQL
  finally Q.Free end;
end;
function TSessionRepository.Find(const TokenHash: string; const NowUtc: TDateTime; out Identity: TIdentity): Boolean;
var Q: TFDQuery;
begin
  Q := Query('SELECT U.ID, U.DISPLAY_NAME FROM AUTH_SESSIONS S JOIN USER_ACCOUNTS U ON U.ID = S.USER_ID WHERE S.TOKEN_HASH = :hash AND S.REVOKED = 0 AND S.EXPIRES_AT > :now AND U.ACTIVE = 1');
  try Q.ParamByName('hash').AsString := TokenHash; Q.ParamByName('now').AsDateTime := NowUtc; Q.Open;
    Result := not Q.Eof;
    if Result then begin
      Identity.UserId := Q.FieldByName('ID').AsString; Identity.DisplayName := Q.FieldByName('DISPLAY_NAME').AsString;
      Identity.Permissions := Strings('SELECT DISTINCT P.PERMISSION_CODE FROM ROLE_PERMISSIONS P JOIN USER_ROLE_LINKS L ON L.ROLE_ID = P.ROLE_ID WHERE L.USER_ID = :id ORDER BY P.PERMISSION_CODE', Identity.UserId);
    end;
  finally Q.Free end;
end;
procedure TSessionRepository.Revoke(const TokenHash: string);
begin ExecuteId('UPDATE AUTH_SESSIONS SET REVOKED = 1 WHERE TOKEN_HASH = :id', TokenHash) end;
procedure TSessionRepository.RevokeUser(const UserId: string);
begin ExecuteId('UPDATE AUTH_SESSIONS SET REVOKED = 1 WHERE USER_ID = :id', UserId) end;
function TCustomerQueries.List(const Q: TPageQuery; out Total: Integer): TArray<TCustomerSummary>;
var Data: TFDQuery; Items: TList<TCustomerSummary>; Item: TCustomerSummary;
begin
  Data := Page('CUSTOMERS', 'NAME', 'ID',
    ['NAME', 'EMAIL', 'VERSION'], Q, Total);
  Items := TList<TCustomerSummary>.Create;
  try while not Data.Eof do begin
    Item.Id := Data.FieldByName('ID').AsString; Item.Name := Data.FieldByName('NAME').AsString;
    Item.Email := Data.FieldByName('EMAIL').AsString; Item.Version := Data.FieldByName('VERSION').AsInteger;
    Items.Add(Item); Data.Next;
  end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;
procedure TSystemLogRepository.Write(const Level, EventName, MessageText: string);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO SYSTEM_LOGS (EVENT_ID, LEVEL_CODE, EVENT_NAME, MESSAGE_TEXT, CORRELATION_ID) VALUES (:id, :level, :event, :message, :correlation)');
  try Q.ParamByName('id').AsString := FScope.NewId; Q.ParamByName('level').AsString := Level;
    Q.ParamByName('event').AsString := Copy(EventName, 1, 120); Q.ParamByName('message').AsString := Copy(MessageText, 1, 1024);
    Q.ParamByName('correlation').AsString := FScope.CorrelationId; Q.ExecSQL
  finally Q.Free end;
end;
function TAuditEventQueries.List(const Q: TPageQuery; out Total: Integer): TArray<TAuditEvent>;
var Data: TFDQuery; Items: TList<TAuditEvent>; Item: TAuditEvent;
begin
  Data := Page('AUDIT_EVENTS', 'ACTION_CODE', 'EVENT_ID',
    ['ACTION=ACTION_CODE', 'ACTOR_ID', 'ENTITY_TYPE', 'CORRELATION_ID',
     'OCCURRED_AT'], Q, Total);
  Items := TList<TAuditEvent>.Create;
  try while not Data.Eof do begin
    Item.Id := Data.FieldByName('EVENT_ID').AsString; Item.ActorId := Data.FieldByName('ACTOR_ID').AsString;
    Item.Action := Data.FieldByName('ACTION_CODE').AsString; Item.EntityType := Data.FieldByName('ENTITY_TYPE').AsString;
    Item.EntityId := Data.FieldByName('ENTITY_ID').AsString; Item.CorrelationId := Data.FieldByName('CORRELATION_ID').AsString;
    Item.OccurredAt := DateToISO8601(Data.FieldByName('OCCURRED_AT').AsDateTime, True);
    Items.Add(Item); Data.Next;
  end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;
function TSystemLogRepository.List(const Q: TPageQuery; out Total: Integer): TArray<TSystemLog>;
var Data: TFDQuery; Items: TList<TSystemLog>; Item: TSystemLog;
begin
  Data := Page('SYSTEM_LOGS', 'EVENT_NAME', 'EVENT_ID',
    ['LEVEL=LEVEL_CODE', 'EVENT_NAME', 'MESSAGE=MESSAGE_TEXT',
     'CORRELATION_ID', 'OCCURRED_AT'], Q, Total);
  Items := TList<TSystemLog>.Create;
  try while not Data.Eof do begin
    Item.Id := Data.FieldByName('EVENT_ID').AsString; Item.Level := Data.FieldByName('LEVEL_CODE').AsString;
    Item.EventName := Data.FieldByName('EVENT_NAME').AsString; Item.MessageText := Data.FieldByName('MESSAGE_TEXT').AsString;
    Item.CorrelationId := Data.FieldByName('CORRELATION_ID').AsString;
    Item.OccurredAt := DateToISO8601(Data.FieldByName('OCCURRED_AT').AsDateTime, True);
    Items.Add(Item); Data.Next;
  end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;
function TUserPreferencesRepository.Get(const UserId: string; out Value: TUserPreferences): Boolean;
var Q: TFDQuery;
begin
  Value.ThemeMode := 'light'; Value.Palette := 'sage-green';
  Q := Query('SELECT THEME_MODE, PALETTE FROM USER_PREFERENCES WHERE USER_ID = :id');
  try
    Q.ParamByName('id').AsString := UserId; Q.Open; Result := not Q.Eof;
    if Result then begin
      Value.ThemeMode := Q.FieldByName('THEME_MODE').AsString;
      Value.Palette := Q.FieldByName('PALETTE').AsString;
    end;
  finally Q.Free end;
end;
procedure TUserPreferencesRepository.Save(const UserId: string; const Value: TUserPreferences);
var Q: TFDQuery;
begin
  Q := Query('UPDATE OR INSERT INTO USER_PREFERENCES (USER_ID, THEME_MODE, PALETTE) VALUES (:id, :theme, :palette) MATCHING (USER_ID)');
  try
    Q.ParamByName('id').AsString := UserId;
    Q.ParamByName('theme').AsString := Value.ThemeMode;
    Q.ParamByName('palette').AsString := Value.Palette;
    Q.ExecSQL;
  finally Q.Free end;
end;
function TDashboardQueries.Counts: TDashboardCounts;
var Q: TFDQuery;
begin
  Q := Query('SELECT (SELECT COUNT(*) FROM CUSTOMERS) AS C, (SELECT COUNT(*) FROM USER_ACCOUNTS) AS U, (SELECT COUNT(*) FROM ROLE_DEFINITIONS) AS R, (SELECT COUNT(*) FROM AUDIT_EVENTS) AS A FROM RDB$DATABASE');
  try Q.Open; Result.Customers := Q.FieldByName('C').AsInteger; Result.Users := Q.FieldByName('U').AsInteger;
    Result.Roles := Q.FieldByName('R').AsInteger; Result.AuditEvents := Q.FieldByName('A').AsInteger
  finally Q.Free end;
end;
end.
