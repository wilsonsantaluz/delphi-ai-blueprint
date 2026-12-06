unit Blueprint.Domain.Management;
interface
uses System.SysUtils;
type
  TPageQuery = record
    Search, Sort: string;
    Page, PageSize: Integer;
    procedure Validate;
  end;
  TAccountDto = record
    Id, Login, DisplayName: string;
    Active: Boolean;
    Version: Integer;
    RoleIds: TArray<string>;
  end;
  TRoleDto = record
    Id, Code, DisplayName: string;
    Version: Integer;
    Permissions: TArray<string>;
  end;
  TCustomerDto = record
    Id, Name, Email: string;
    Version: Integer;
  end;
  TEventDto = record
    Id, ActorId, Action, EntityType, EntityId, CorrelationId, OccurredAt: string;
  end;
  TLogDto = record
    Id, Level, EventName, MessageText, CorrelationId, OccurredAt: string;
  end;
  TDashboardDto = record
    Customers, Users, Roles, AuditEvents: Integer;
  end;
  TIdentity = record
    UserId, DisplayName: string;
    Permissions: TArray<string>;
  end;
  TSessionDto = record
    Token: string;
    ExpiresAt: TDateTime;
    Identity: TIdentity;
  end;
  TPreferencesDto = record
    ThemeMode: string;
    Palette: string;
  end;
  EAuthentication = class(Exception);
  EResourceNotFound = class(Exception);
  EResourceConflict = class(Exception);
  EResourceVersion = class(Exception);
  IAccountRepository = interface
    ['{6B080279-732D-4139-86C3-D745D6D9A9F1}']
    function List(const Q: TPageQuery; out Total: Integer): TArray<TAccountDto>;
    function Find(const Id: string; out Value: TAccountDto): Boolean;
    function Credentials(const Login: string; out Account: TAccountDto; out Hash: string): Boolean;
    procedure Insert(const Value: TAccountDto; const Hash: string);
    function Update(const Value: TAccountDto; const Hash: string; Expected: Integer): Boolean;
    function Delete(const Id: string; Expected: Integer): Boolean;
    function Count: Integer;
    function Permissions(const UserId: string): TArray<string>;
  end;
  IRoleRepository = interface
    ['{CDBF6E17-9947-45D6-91ED-9ED01183EEFE}']
    function List(const Q: TPageQuery; out Total: Integer): TArray<TRoleDto>;
    function Find(const Id: string; out Value: TRoleDto): Boolean;
    procedure Insert(const Value: TRoleDto);
    function Update(const Value: TRoleDto; Expected: Integer): Boolean;
    function Delete(const Id: string; Expected: Integer): Boolean;
  end;
  ISessionRepository = interface
    ['{BDB27B55-0C70-42E9-905A-24A64B3DE8D3}']
    procedure Insert(const TokenHash, UserId: string; ExpiresAt: TDateTime);
    function Find(const TokenHash: string; NowUtc: TDateTime; out Identity: TIdentity): Boolean;
    procedure Revoke(const TokenHash: string);
    procedure RevokeUser(const UserId: string);
  end;
  ICustomerQueries = interface
    ['{F64420C0-3D7F-4FFD-BB7F-9BA5C1CB01C9}']
    function List(const Q: TPageQuery; out Total: Integer): TArray<TCustomerDto>;
  end;
  IObservabilityRepository = interface
    ['{F6AA52B3-88D2-4CB1-918C-017A24271004}']
    procedure Audit(const Action, EntityType, EntityId: string);
    procedure Log(const Level, EventName, MessageText: string);
    function AuditList(const Q: TPageQuery; out Total: Integer): TArray<TEventDto>;
    function LogList(const Q: TPageQuery; out Total: Integer): TArray<TLogDto>;
    function Dashboard: TDashboardDto;
  end;
  IUserPreferencesRepository = interface
    ['{0E4EF0A4-2D1B-4C77-9A55-4D0C5F0B6A21}']
    function Get(const UserId: string; out Value: TPreferencesDto): Boolean;
    procedure Save(const UserId: string; const Value: TPreferencesDto);
  end;
  IPasswordService = interface
    ['{99FF46F8-3CD1-419A-A41A-82A46D6095C8}']
    function Hash(const Password: string): string;
    function Verify(const Password, StoredHash: string): Boolean;
    function NewToken: string;
    function TokenHash(const Token: string): string;
  end;
function PermissionNames: TArray<string>;
implementation
uses Blueprint.Domain.Errors;
procedure TPageQuery.Validate;
var Spec: string; I: Integer;
begin
  if (Page < 1) or (Page > 100000) or (PageSize < 1) or (PageSize > 100) or (Length(Search) > 120) then
    raise EDomainValidation.Create('Invalid paging or search; page_size must be 1..100.');
  Spec := Sort;
  if Spec = '' then Exit;
  if Spec[1] = '-' then Spec := Copy(Spec, 2, MaxInt);
  if Spec = '' then
    raise EDomainValidation.Create('Sort must be a field name, optionally prefixed with "-".');
  // The syntax is generic; each repository decides which fields it may sort by.
  if (Length(Spec) > 40) or not CharInSet(Spec[1], ['a'..'z', 'A'..'Z']) then
    raise EDomainValidation.Create('Sort must be a field name, optionally prefixed with "-".');
  for I := 2 to Length(Spec) do
    if not CharInSet(Spec[I], ['a'..'z', 'A'..'Z', '0'..'9', '_']) then
      raise EDomainValidation.Create('Sort must be a field name, optionally prefixed with "-".');
end;
function PermissionNames: TArray<string>;
begin
  Result := ['customers.read','customers.write','customers.delete','users.manage',
    'roles.manage','audit.read','logs.read','dashboard.read'];
end;
end.
