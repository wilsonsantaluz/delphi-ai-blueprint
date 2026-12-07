unit Blueprint.Tests.Fakes;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DUnitX.TestFramework,
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Core.Identity,
  Blueprint.Domain.Core.Audit,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Domain.Dashboard.Counts,
  Blueprint.Domain.Preferences.Repository,
  Blueprint.Application.Core.Authorization;

type
  TRolesFake = class(TInterfacedObject, IRoleRepository)
  public
    Items: TList<TRole>;
    constructor Create;
    destructor Destroy; override;
    function List(const Q: TPageQuery; out Total: Integer): TArray<TRole>;
    function Find(const Id: string; out Value: TRole): Boolean;
    procedure Insert(const Value: TRole);
    function Update(const Value: TRole; const Expected: Integer): Boolean;
    function Delete(const Id: string; const Expected: Integer): Boolean;
  end;

  TAccountsFake = class(TInterfacedObject, IAccountRepository)
  public
    Items: TList<TAccount>;
    Hashes: TDictionary<string, string>;
    Roles: TRolesFake;
    constructor Create;
    destructor Destroy; override;
    function List(const Q: TPageQuery; out Total: Integer): TArray<TAccount>;
    function Find(const Id: string; out Value: TAccount): Boolean;
    function Credentials(const Login: string; out Account: TAccount; out Hash: string): Boolean;
    procedure Insert(const Value: TAccount; const Hash: string);
    function Update(const Value: TAccount; const Hash: string; const Expected: Integer): Boolean;
    function Delete(const Id: string; const Expected: Integer): Boolean;
    function Count: Integer;
    function Permissions(const UserId: string): TArray<string>;
  end;

  TSessionRow = class
  public
    UserId: string;
    ExpiresAt: TDateTime;
    Revoked: Boolean;
  end;

  TSessionsFake = class(TInterfacedObject, ISessionRepository)
  public
    Rows: TDictionary<string, TSessionRow>;
    Accounts: TAccountsFake;
    constructor Create;
    destructor Destroy; override;
    procedure Insert(const TokenHash, UserId: string; const ExpiresAt: TDateTime);
    function Find(const TokenHash: string; const NowUtc: TDateTime; out Identity: TIdentity): Boolean;
    procedure Revoke(const TokenHash: string);
    procedure RevokeUser(const UserId: string);
  end;

  TWorkFake = class(TInterfacedObject, IUnitOfWork, IIdGenerator)
  private
    FActive: Boolean;
  public
    Begins, Commits, Rollbacks, Seeds: Integer;
    procedure BeginTransaction;
    procedure Commit;
    procedure Rollback;
    function NewId: string;
  end;

  TPasswordsFake = class(TInterfacedObject, IPasswordService)
  public
    function Hash(const Password: string): string;
    function Verify(const Password, StoredHash: string): Boolean;
    function NewToken: string;
    function TokenHash(const Token: string): string;
  end;

  TObservabilityFake = class(TInterfacedObject, IAuditWriter, IDashboardQueries)
  public
    Events: TList<string>;
    constructor Create;
    destructor Destroy; override;
    procedure Append(const AAction, AEntityType, AEntityId: string);
    function Counts: TDashboardCounts;
  end;

  TPreferencesFake = class(TInterfacedObject, IUserPreferencesRepository)
  public
    Items: TDictionary<string, TUserPreferences>;
    constructor Create;
    destructor Destroy; override;
    function Get(const UserId: string; out Value: TUserPreferences): Boolean;
    procedure Save(const UserId: string; const Value: TUserPreferences);
  end;

  // Builds one connected set of fakes. The interface fields keep every fake
  // alive until the world is freed, whether or not a use case received it.
  TFakeWorld = class
  private
    FKeep: TArray<IInterface>;
  public
    Accounts: TAccountsFake;
    Roles: TRolesFake;
    Sessions: TSessionsFake;
    Work: TWorkFake;
    Passwords: TPasswordsFake;
    Observability: TObservabilityFake;
    Preferences: TPreferencesFake;
    constructor Create;
    procedure Grant(const AccountId, Login, Password, RoleCode: string;
      const Permissions: array of string);
  end;

const
  ActorId = '11111111-1111-4111-8111-111111111111';
  RoleId = '22222222-2222-4222-8222-222222222222';
  OtherId = '33333333-3333-4333-8333-333333333333';

function IdentityWith(const Permissions: array of string): TIdentity;
function AnonymousIdentity: TIdentity;
function Policy(const Identity: TIdentity): IIdentityPolicy;
function AdminPolicy: IIdentityPolicy;

implementation

{ TRolesFake }

constructor TRolesFake.Create;
begin inherited Create; Items := TList<TRole>.Create end;
destructor TRolesFake.Destroy;
begin Items.Free; inherited end;
function TRolesFake.List(const Q: TPageQuery; out Total: Integer): TArray<TRole>;
begin Result := Items.ToArray; Total := Length(Result) end;
function TRolesFake.Find(const Id: string; out Value: TRole): Boolean;
var Item: TRole;
begin
  Result := False;
  for Item in Items do
    if Item.Id = Id then begin Value := Item; Exit(True) end;
end;
procedure TRolesFake.Insert(const Value: TRole);
begin Items.Add(Value) end;
function TRolesFake.Update(const Value: TRole; const Expected: Integer): Boolean;
var I: Integer;
begin
  Result := False;
  for I := 0 to Items.Count - 1 do
    if Items[I].Id = Value.Id then
    begin
      Result := Items[I].Version = Expected;
      if Result then Items[I] := Value;
      Exit;
    end;
end;
function TRolesFake.Delete(const Id: string; const Expected: Integer): Boolean;
var I: Integer;
begin
  Result := False;
  for I := 0 to Items.Count - 1 do
    if (Items[I].Id = Id) and (Items[I].Version = Expected) then
    begin Items.Delete(I); Exit(True) end;
end;

{ TAccountsFake }

constructor TAccountsFake.Create;
begin
  inherited Create;
  Items := TList<TAccount>.Create;
  Hashes := TDictionary<string, string>.Create;
end;
destructor TAccountsFake.Destroy;
begin Hashes.Free; Items.Free; inherited end;
function TAccountsFake.List(const Q: TPageQuery; out Total: Integer): TArray<TAccount>;
var Copy: TArray<TAccount>;
begin
  Copy := Items.ToArray; Total := Length(Copy); Result := Copy;
end;
function TAccountsFake.Find(const Id: string; out Value: TAccount): Boolean;
var Item: TAccount;
begin
  Result := False;
  for Item in Items do
    if Item.Id = Id then begin Value := Item; Exit(True) end;
end;
function TAccountsFake.Credentials(const Login: string; out Account: TAccount; out Hash: string): Boolean;
var Item: TAccount;
begin
  Result := False; Hash := '';
  for Item in Items do
    if SameText(Item.Login, Login) then
    begin
      Account := Item;
      if not Hashes.TryGetValue(Item.Id, Hash) then Hash := '';
      Exit(True);
    end;
end;
procedure TAccountsFake.Insert(const Value: TAccount; const Hash: string);
begin
  Items.Add(Value);
  Hashes.AddOrSetValue(Value.Id, Hash);
end;
function TAccountsFake.Update(const Value: TAccount; const Hash: string; const Expected: Integer): Boolean;
var I: Integer;
begin
  Result := False;
  for I := 0 to Items.Count - 1 do
    if Items[I].Id = Value.Id then
    begin
      Result := Items[I].Version = Expected;
      if Result then
      begin
        Items[I] := Value;
        if Hash <> '' then Hashes.AddOrSetValue(Value.Id, Hash);
      end;
      Exit;
    end;
end;
function TAccountsFake.Delete(const Id: string; const Expected: Integer): Boolean;
var I: Integer;
begin
  Result := False;
  for I := 0 to Items.Count - 1 do
    if (Items[I].Id = Id) and (Items[I].Version = Expected) then
    begin
      Hashes.Remove(Id); Items.Delete(I); Exit(True)
    end;
end;
function TAccountsFake.Count: Integer;
begin Result := Items.Count end;
function TAccountsFake.Permissions(const UserId: string): TArray<string>;
var Account: TAccount; Role: TRole; Id, P: string; Values: TList<string>;
begin
  Values := TList<string>.Create;
  try
    if Find(UserId, Account) and (Roles <> nil) then
      for Id in Account.RoleIds do
        if Roles.Find(Id, Role) then
          for P in Role.Permissions do
            if Values.IndexOf(P) < 0 then Values.Add(P);
    Result := Values.ToArray;
  finally Values.Free end;
end;

{ TSessionsFake }

constructor TSessionsFake.Create;
begin inherited Create; Rows := TDictionary<string, TSessionRow>.Create end;
destructor TSessionsFake.Destroy;
var Row: TSessionRow;
begin
  for Row in Rows.Values do Row.Free;
  Rows.Free;
  inherited;
end;
procedure TSessionsFake.Insert(const TokenHash, UserId: string; const ExpiresAt: TDateTime);
var Row: TSessionRow;
begin
  Row := TSessionRow.Create; Row.UserId := UserId; Row.ExpiresAt := ExpiresAt;
  Rows.AddOrSetValue(TokenHash, Row);
end;
function TSessionsFake.Find(const TokenHash: string; const NowUtc: TDateTime; out Identity: TIdentity): Boolean;
var Row: TSessionRow; Account: TAccount;
begin
  Result := False;
  if not Rows.TryGetValue(TokenHash, Row) or Row.Revoked or (Row.ExpiresAt <= NowUtc) then Exit;
  if not Accounts.Find(Row.UserId, Account) or not Account.Active then Exit;
  Identity.UserId := Account.Id;
  Identity.DisplayName := Account.DisplayName;
  Identity.Permissions := Accounts.Permissions(Account.Id);
  Result := True;
end;
procedure TSessionsFake.Revoke(const TokenHash: string);
var Row: TSessionRow;
begin
  if Rows.TryGetValue(TokenHash, Row) then Row.Revoked := True;
end;
procedure TSessionsFake.RevokeUser(const UserId: string);
var Row: TSessionRow;
begin
  for Row in Rows.Values do
    if Row.UserId = UserId then Row.Revoked := True;
end;

{ TWorkFake }

procedure TWorkFake.BeginTransaction;
begin
  if FActive then raise Exception.Create('Nested transaction');
  FActive := True; Inc(Begins);
end;
procedure TWorkFake.Commit;
begin
  if not FActive then raise Exception.Create('No transaction');
  FActive := False; Inc(Commits);
end;
procedure TWorkFake.Rollback;
begin FActive := False; Inc(Rollbacks) end;
function TWorkFake.NewId: string;
begin
  Inc(Seeds);
  Result := Format('00000000-0000-4000-8000-%.12d', [Seeds]);
end;

{ TPasswordsFake }

function TPasswordsFake.Hash(const Password: string): string;
begin Result := 'hash:' + Password end;
function TPasswordsFake.Verify(const Password, StoredHash: string): Boolean;
begin Result := StoredHash = 'hash:' + Password end;
function TPasswordsFake.NewToken: string;
begin Result := StringOfChar('a', 64) end;
function TPasswordsFake.TokenHash(const Token: string): string;
begin Result := Token end;

{ TObservabilityFake }

constructor TObservabilityFake.Create;
begin
  inherited Create;
  Events := TList<string>.Create;
end;
destructor TObservabilityFake.Destroy;
begin Events.Free; inherited end;
procedure TObservabilityFake.Append(const AAction, AEntityType, AEntityId: string);
begin Events.Add(AAction) end;
function TObservabilityFake.Counts: TDashboardCounts;
begin Result.Customers := 0; Result.Users := 0; Result.Roles := 0; Result.AuditEvents := 0 end;

{ TPreferencesFake }

constructor TPreferencesFake.Create;
begin inherited Create; Items := TDictionary<string, TUserPreferences>.Create end;
destructor TPreferencesFake.Destroy;
begin Items.Free; inherited end;
function TPreferencesFake.Get(const UserId: string; out Value: TUserPreferences): Boolean;
begin
  Value.ThemeMode := 'light'; Value.Palette := 'sage-green';
  if Items.TryGetValue(UserId, Value) then Exit(True);
  Value.ThemeMode := 'light'; Value.Palette := 'sage-green';
  Result := False;
end;
procedure TPreferencesFake.Save(const UserId: string; const Value: TUserPreferences);
begin Items.AddOrSetValue(UserId, Value) end;

{ TFakeWorld }

constructor TFakeWorld.Create;
begin
  inherited Create;
  Roles := TRolesFake.Create;
  Accounts := TAccountsFake.Create;
  Accounts.Roles := Roles;
  Sessions := TSessionsFake.Create;
  Sessions.Accounts := Accounts;
  Work := TWorkFake.Create;
  Passwords := TPasswordsFake.Create;
  Observability := TObservabilityFake.Create;
  Preferences := TPreferencesFake.Create;
  FKeep := [Roles as IInterface, Accounts as IInterface, Sessions as IInterface,
    Work as IInterface, Passwords as IInterface, Observability as IInterface,
    Preferences as IInterface];
end;

procedure TFakeWorld.Grant(const AccountId, Login, Password, RoleCode: string;
  const Permissions: array of string);
var Account: TAccount; Definition: TRole; P: string; Values: TList<string>;
begin
  Values := TList<string>.Create;
  try
    for P in Permissions do Values.Add(P);
    Definition.Id := RoleId; Definition.Code := RoleCode;
    Definition.DisplayName := RoleCode; Definition.Version := 1;
    Definition.Permissions := Values.ToArray;
  finally Values.Free end;
  Roles.Insert(Definition);
  Account.Id := AccountId; Account.Login := Login; Account.DisplayName := Login;
  Account.Active := True; Account.Version := 1; Account.RoleIds := [Definition.Id];
  Accounts.Insert(Account, Passwords.Hash(Password));
end;

function IdentityWith(const Permissions: array of string): TIdentity;
var P: string; Values: TList<string>;
begin
  Result.UserId := ActorId; Result.DisplayName := 'Tester';
  Values := TList<string>.Create;
  try
    for P in Permissions do Values.Add(P);
    Result.Permissions := Values.ToArray;
  finally Values.Free end;
end;
function AnonymousIdentity: TIdentity;
begin Result := Default(TIdentity) end;
function Policy(const Identity: TIdentity): IIdentityPolicy;
begin
  Result := TIdentityPolicy.Create(Identity);
end;
function AdminPolicy: IIdentityPolicy;
begin
  Result := Policy(IdentityWith(['customers.read', 'customers.write',
    'customers.delete', 'users.manage', 'roles.manage', 'audit.read', 'logs.read',
    'dashboard.read']));
end;

end.
