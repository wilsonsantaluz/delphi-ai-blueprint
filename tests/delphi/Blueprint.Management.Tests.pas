unit Blueprint.Management.Tests;

interface

uses
  System.SysUtils, System.DateUtils, System.Generics.Collections, DUnitX.TestFramework,
  Blueprint.Domain.Ports, Blueprint.Domain.Management,
  Blueprint.Application.Administration;

type
  TRolesFake = class(TInterfacedObject, IRoleRepository)
  public
    Items: TList<TRoleDto>;
    constructor Create;
    destructor Destroy; override;
    function List(const Q: TPageQuery; out Total: Integer): TArray<TRoleDto>;
    function Find(const Id: string; out Value: TRoleDto): Boolean;
    procedure Insert(const Value: TRoleDto);
    function Update(const Value: TRoleDto; Expected: Integer): Boolean;
    function Delete(const Id: string; Expected: Integer): Boolean;
  end;

  TAccountsFake = class(TInterfacedObject, IAccountRepository)
  public
    Items: TList<TAccountDto>;
    Hashes: TDictionary<string, string>;
    Roles: TRolesFake;
    constructor Create;
    destructor Destroy; override;
    function List(const Q: TPageQuery; out Total: Integer): TArray<TAccountDto>;
    function Find(const Id: string; out Value: TAccountDto): Boolean;
    function Credentials(const Login: string; out Account: TAccountDto; out Hash: string): Boolean;
    procedure Insert(const Value: TAccountDto; const Hash: string);
    function Update(const Value: TAccountDto; const Hash: string; Expected: Integer): Boolean;
    function Delete(const Id: string; Expected: Integer): Boolean;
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
    procedure Insert(const TokenHash, UserId: string; ExpiresAt: TDateTime);
    function Find(const TokenHash: string; NowUtc: TDateTime; out Identity: TIdentity): Boolean;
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

  TObservabilityFake = class(TInterfacedObject, IObservabilityRepository)
  public
    Events: TList<string>;
    Logs: TList<string>;
    constructor Create;
    destructor Destroy; override;
    procedure Audit(const Action, EntityType, EntityId: string);
    procedure Log(const Level, EventName, MessageText: string);
    function AuditList(const Q: TPageQuery; out Total: Integer): TArray<TEventDto>;
    function LogList(const Q: TPageQuery; out Total: Integer): TArray<TLogDto>;
    function Dashboard: TDashboardDto;
  end;

  TCustomerQueriesFake = class(TInterfacedObject, ICustomerQueries)
  public
    function List(const Q: TPageQuery; out Total: Integer): TArray<TCustomerDto>;
  end;

  TPreferencesFake = class(TInterfacedObject, IUserPreferencesRepository)
  public
    Items: TDictionary<string, TPreferencesDto>;
    constructor Create;
    destructor Destroy; override;
    function Get(const UserId: string; out Value: TPreferencesDto): Boolean;
    procedure Save(const UserId: string; const Value: TPreferencesDto);
  end;

  [TestFixture]
  TManagementTests = class
  private
    FAccounts: TAccountsFake;
    FRoles: TRolesFake;
    FSessions: TSessionsFake;
    FWork: TWorkFake;
    FPasswords: TPasswordsFake;
    FObservability: TObservabilityFake;
    FQueries: TCustomerQueriesFake;
    FPreferences: TPreferencesFake;
    FAdmin: TAdministration;
    FAuth: TAuthentication;
    function IdentityWith(const Permissions: array of string): TIdentity;
    function AnonymousIdentity: TIdentity;
    function BuildAdmin(const Identity: TIdentity): TAdministration;
    procedure Grant(const AccountId, Login, Password, RoleCode: string;
      const Permissions: array of string);
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure BootstrapCreatesAdministratorAndRole;
    [Test] procedure BootstrapRefusesWhenUsersExist;
    [Test] procedure LoginRejectsUnknownUser;
    [Test] procedure LoginRejectsWrongPassword;
    [Test] procedure LoginRejectsInactiveUser;
    [Test] procedure LoginIssuesSessionWithPermissions;
    [Test] procedure SessionExpiryAndRevocationAreEnforced;
    [Test] procedure LogoutRevokesSession;
    [Test] procedure EmptyIdentityIsUnauthenticated;
    [Test] procedure MissingPermissionIsDenied;
    [Test] procedure SaveUserRequiresPasswordForNewAccount;
    [Test] procedure SaveUserRefusesSelfEdit;
    [Test] procedure SaveUserUpdateVersionsAndRevokesSessions;
    [Test] procedure BuiltInAdministratorRoleIsProtected;
    [Test] procedure PreferencesRequireActorAndValidate;
    [Test] procedure PreferencesRoundTrip;
  end;

implementation

uses Blueprint.Domain.Errors;

const
  ActorId = '11111111-1111-4111-8111-111111111111';
  RoleId = '22222222-2222-4222-8222-222222222222';
  OtherId = '33333333-3333-4333-8333-333333333333';

{ TRolesFake }

constructor TRolesFake.Create;
begin inherited Create; Items := TList<TRoleDto>.Create end;
destructor TRolesFake.Destroy;
begin Items.Free; inherited end;
function TRolesFake.List(const Q: TPageQuery; out Total: Integer): TArray<TRoleDto>;
begin Result := Items.ToArray; Total := Length(Result) end;
function TRolesFake.Find(const Id: string; out Value: TRoleDto): Boolean;
var Item: TRoleDto;
begin
  Result := False;
  for Item in Items do
    if Item.Id = Id then begin Value := Item; Exit(True) end;
end;
procedure TRolesFake.Insert(const Value: TRoleDto);
begin Items.Add(Value) end;
function TRolesFake.Update(const Value: TRoleDto; Expected: Integer): Boolean;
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
function TRolesFake.Delete(const Id: string; Expected: Integer): Boolean;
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
  Items := TList<TAccountDto>.Create;
  Hashes := TDictionary<string, string>.Create;
end;
destructor TAccountsFake.Destroy;
begin Hashes.Free; Items.Free; inherited end;
function TAccountsFake.List(const Q: TPageQuery; out Total: Integer): TArray<TAccountDto>;
var Copy: TArray<TAccountDto>;
begin
  Copy := Items.ToArray; Total := Length(Copy); Result := Copy;
end;
function TAccountsFake.Find(const Id: string; out Value: TAccountDto): Boolean;
var Item: TAccountDto;
begin
  Result := False;
  for Item in Items do
    if Item.Id = Id then begin Value := Item; Exit(True) end;
end;
function TAccountsFake.Credentials(const Login: string; out Account: TAccountDto; out Hash: string): Boolean;
var Item: TAccountDto;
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
procedure TAccountsFake.Insert(const Value: TAccountDto; const Hash: string);
begin
  Items.Add(Value);
  Hashes.AddOrSetValue(Value.Id, Hash);
end;
function TAccountsFake.Update(const Value: TAccountDto; const Hash: string; Expected: Integer): Boolean;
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
function TAccountsFake.Delete(const Id: string; Expected: Integer): Boolean;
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
var Account: TAccountDto; Role: TRoleDto; Id, P: string; Values: TList<string>;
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
procedure TSessionsFake.Insert(const TokenHash, UserId: string; ExpiresAt: TDateTime);
var Row: TSessionRow;
begin
  Row := TSessionRow.Create; Row.UserId := UserId; Row.ExpiresAt := ExpiresAt;
  Rows.AddOrSetValue(TokenHash, Row);
end;
function TSessionsFake.Find(const TokenHash: string; NowUtc: TDateTime; out Identity: TIdentity): Boolean;
var Row: TSessionRow; Account: TAccountDto;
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
  Logs := TList<string>.Create;
end;
destructor TObservabilityFake.Destroy;
begin Logs.Free; Events.Free; inherited end;
procedure TObservabilityFake.Audit(const Action, EntityType, EntityId: string);
begin Events.Add(Action) end;
procedure TObservabilityFake.Log(const Level, EventName, MessageText: string);
begin Logs.Add(EventName) end;
function TObservabilityFake.AuditList(const Q: TPageQuery; out Total: Integer): TArray<TEventDto>;
begin Result := []; Total := 0 end;
function TObservabilityFake.LogList(const Q: TPageQuery; out Total: Integer): TArray<TLogDto>;
begin Result := []; Total := 0 end;
function TObservabilityFake.Dashboard: TDashboardDto;
begin Result.Customers := 0; Result.Users := 0; Result.Roles := 0; Result.AuditEvents := 0 end;

{ TCustomerQueriesFake }

function TCustomerQueriesFake.List(const Q: TPageQuery; out Total: Integer): TArray<TCustomerDto>;
begin Result := []; Total := 0 end;

{ TPreferencesFake }

constructor TPreferencesFake.Create;
begin inherited Create; Items := TDictionary<string, TPreferencesDto>.Create end;
destructor TPreferencesFake.Destroy;
begin Items.Free; inherited end;
function TPreferencesFake.Get(const UserId: string; out Value: TPreferencesDto): Boolean;
begin
  Value.ThemeMode := 'light'; Value.Palette := 'sage-green';
  if Items.TryGetValue(UserId, Value) then Exit(True);
  Value.ThemeMode := 'light'; Value.Palette := 'sage-green';
  Result := False;
end;
procedure TPreferencesFake.Save(const UserId: string; const Value: TPreferencesDto);
begin Items.AddOrSetValue(UserId, Value) end;

{ TManagementTests }

function TManagementTests.IdentityWith(const Permissions: array of string): TIdentity;
var P: string; Values: TList<string>;
begin
  Result.UserId := ActorId; Result.DisplayName := 'Tester';
  Values := TList<string>.Create;
  try
    for P in Permissions do Values.Add(P);
    Result.Permissions := Values.ToArray;
  finally Values.Free end;
end;

function TManagementTests.AnonymousIdentity: TIdentity;
begin Result := Default(TIdentity) end;

function TManagementTests.BuildAdmin(const Identity: TIdentity): TAdministration;
var Access: IAuthorization;
begin
  Access := TIdentityPolicy.Create(Identity);
  Result := TAdministration.Create(FAccounts, FRoles, FSessions, FObservability,
    FQueries, FPreferences, FWork, FWork, Access, FPasswords, Identity.UserId);
end;

procedure TManagementTests.Grant(const AccountId, Login, Password, RoleCode: string;
  const Permissions: array of string);
var Account: TAccountDto; Definition: TRoleDto; P: string; Values: TList<string>;
begin
  Values := TList<string>.Create;
  try
    for P in Permissions do Values.Add(P);
    Definition.Id := RoleId; Definition.Code := RoleCode;
    Definition.DisplayName := RoleCode; Definition.Version := 1;
    Definition.Permissions := Values.ToArray;
  finally Values.Free end;
  FRoles.Insert(Definition);
  Account.Id := AccountId; Account.Login := Login; Account.DisplayName := Login;
  Account.Active := True; Account.Version := 1; Account.RoleIds := [Definition.Id];
  FAccounts.Insert(Account, FPasswords.Hash(Password));
end;

procedure TManagementTests.Setup;
begin
  FRoles := TRolesFake.Create;
  FAccounts := TAccountsFake.Create;
  FAccounts.Roles := FRoles;
  FSessions := TSessionsFake.Create;
  FSessions.Accounts := FAccounts;
  FWork := TWorkFake.Create;
  FPasswords := TPasswordsFake.Create;
  FObservability := TObservabilityFake.Create;
  FQueries := TCustomerQueriesFake.Create;
  FPreferences := TPreferencesFake.Create;
  FAdmin := BuildAdmin(IdentityWith(['customers.read', 'customers.write',
    'customers.delete', 'users.manage', 'roles.manage', 'audit.read', 'logs.read',
    'dashboard.read']));
  FAuth := TAuthentication.Create(FAccounts, FSessions, FWork, FPasswords, 'hash:dummy');
end;

procedure TManagementTests.TearDown;
begin
  FAuth.Free;
  FAdmin.Free;
  // The fakes are owned by the interfaces held by the objects above.
  FWork := nil; FPasswords := nil; FObservability := nil;
  FQueries := nil; FPreferences := nil;
  FSessions := nil; FAccounts := nil; FRoles := nil;
end;

procedure TManagementTests.BootstrapCreatesAdministratorAndRole;
var Bootstrap: TAdministration;
begin
  Bootstrap := BuildAdmin(AnonymousIdentity);
  try
    Bootstrap.BootstrapAdmin('root', 'Secret-Password-1');
  finally Bootstrap.Free end;
  Assert.AreEqual(1, FAccounts.Count);
  Assert.AreEqual(1, FRoles.Items.Count);
  Assert.AreEqual('administrator', FRoles.Items[0].Code);
  Assert.AreEqual(Length(PermissionNames), Length(FRoles.Items[0].Permissions));
  Assert.IsTrue(FObservability.Events.Contains('users.bootstrapped'));
end;

procedure TManagementTests.BootstrapRefusesWhenUsersExist;
var Bootstrap: TAdministration;
begin
  Grant(ActorId, 'root', 'Secret-Password-1', 'operator', ['customers.read']);
  Bootstrap := BuildAdmin(AnonymousIdentity);
  try
    Assert.WillRaise(procedure begin Bootstrap.BootstrapAdmin('other', 'Secret-Password-1') end,
      EDomainValidation);
  finally Bootstrap.Free end;
  Assert.AreEqual(1, FAccounts.Count);
end;

procedure TManagementTests.LoginRejectsUnknownUser;
begin
  Assert.WillRaise(procedure begin FAuth.Login('ghost', 'whatever') end, EAuthentication);
  Assert.AreEqual(0, FSessions.Rows.Count);
end;

procedure TManagementTests.LoginRejectsWrongPassword;
begin
  Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Assert.WillRaise(procedure begin FAuth.Login('ada', 'Wrong-Password-1') end, EAuthentication);
  Assert.AreEqual(0, FSessions.Rows.Count);
end;

procedure TManagementTests.LoginRejectsInactiveUser;
var Account: TAccountDto;
begin
  Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Account := FAccounts.Items[0];
  Account.Active := False;
  FAccounts.Items[0] := Account;
  Assert.WillRaise(procedure begin FAuth.Login('ada', 'Secret-Password-1') end, EAuthentication);
end;

procedure TManagementTests.LoginIssuesSessionWithPermissions;
var Session: TSessionDto;
begin
  Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read', 'customers.write']);
  Session := FAuth.Login('ada', 'Secret-Password-1');
  Assert.AreEqual(64, Length(Session.Token));
  Assert.AreEqual(ActorId, Session.Identity.UserId);
  Assert.AreEqual(2, Length(Session.Identity.Permissions));
  Assert.AreEqual(1, FSessions.Rows.Count);
  Assert.IsTrue(Session.ExpiresAt > TTimeZone.Local.ToUniversalTime(Now));
end;

procedure TManagementTests.SessionExpiryAndRevocationAreEnforced;
var Session: TSessionDto; Row: TSessionRow;
begin
  Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Session := FAuth.Login('ada', 'Secret-Password-1');
  Assert.AreEqual(ActorId, FAuth.Authenticate(Session.Token).UserId);
  Assert.WillRaise(procedure begin FAuth.Authenticate('short') end, EAuthentication);
  Assert.WillRaise(procedure begin FAuth.Authenticate(StringOfChar('b', 64)) end, EAuthentication);
  Row := FSessions.Rows[Session.Token];
  Row.ExpiresAt := Now - 1;
  Assert.WillRaise(procedure begin FAuth.Authenticate(Session.Token) end, EAuthentication);
  Row.ExpiresAt := Now + 1;
  Row.Revoked := True;
  Assert.WillRaise(procedure begin FAuth.Authenticate(Session.Token) end, EAuthentication);
end;

procedure TManagementTests.LogoutRevokesSession;
var Session: TSessionDto;
begin
  Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Session := FAuth.Login('ada', 'Secret-Password-1');
  FAuth.Logout(Session.Token);
  Assert.WillRaise(procedure begin FAuth.Authenticate(Session.Token) end, EAuthentication);
end;

procedure TManagementTests.EmptyIdentityIsUnauthenticated;
var Anonymous: TAdministration; Q: TPageQuery; Total: Integer;
begin
  Anonymous := BuildAdmin(AnonymousIdentity);
  try
    Q.Page := 1; Q.PageSize := 20;
    Assert.WillRaise(procedure begin Anonymous.Users(Q, Total) end, EAuthentication);
  finally Anonymous.Free end;
end;

procedure TManagementTests.MissingPermissionIsDenied;
var Limited: TAdministration; Q: TPageQuery; Total: Integer;
begin
  Limited := BuildAdmin(IdentityWith(['dashboard.read']));
  try
    Q.Page := 1; Q.PageSize := 20;
    Assert.WillRaise(procedure begin Limited.Users(Q, Total) end, EPermissionDenied);
    Assert.WillRaise(procedure begin Limited.DeleteUser(OtherId, 1) end, EPermissionDenied);
    Limited.Dashboard;
  finally Limited.Free end;
end;

procedure TManagementTests.SaveUserRequiresPasswordForNewAccount;
var NewUser: TAccountDto;
begin
  NewUser.Login := 'new'; NewUser.DisplayName := 'New'; NewUser.Active := True; NewUser.RoleIds := [];
  Assert.WillRaise(procedure begin FAdmin.SaveUser(NewUser, '', 0) end, EDomainValidation);
  Assert.AreEqual(0, FAccounts.Count);
end;

procedure TManagementTests.SaveUserRefusesSelfEdit;
var SelfAccount: TAccountDto;
begin
  SelfAccount.Id := ActorId; SelfAccount.Login := 'me'; SelfAccount.DisplayName := 'Me';
  SelfAccount.Active := True;
  Assert.WillRaise(procedure begin FAdmin.SaveUser(SelfAccount, 'Secret-Password-1', 1) end,
    EDomainValidation);
end;

procedure TManagementTests.SaveUserUpdateVersionsAndRevokesSessions;
var NewUser, Saved: TAccountDto; Session: TSessionDto;
begin
  Grant(OtherId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Session := FAuth.Login('ada', 'Secret-Password-1');
  NewUser.Id := OtherId; NewUser.Login := 'ada'; NewUser.DisplayName := 'Ada Lovelace';
  NewUser.Active := True; NewUser.RoleIds := [RoleId];
  Saved := FAdmin.SaveUser(NewUser, '', 1);
  Assert.AreEqual(2, Saved.Version);
  Assert.AreEqual('Ada Lovelace', FAccounts.Items[0].DisplayName);
  Assert.IsTrue(FSessions.Rows[Session.Token].Revoked);
  Assert.WillRaise(procedure begin FAdmin.SaveUser(NewUser, '', 1) end, EResourceVersion);
end;

procedure TManagementTests.BuiltInAdministratorRoleIsProtected;
var Role: TRoleDto;
begin
  Role.Code := 'administrator'; Role.DisplayName := 'Administrator';
  Role.Permissions := ['customers.read']; Role.Version := 1;
  Assert.WillRaise(procedure begin FAdmin.SaveRole(Role, 0) end, EDomainValidation);
  Role.Id := RoleId;
  FRoles.Insert(Role);
  Assert.WillRaise(procedure begin FAdmin.DeleteRole(RoleId, 1) end, EDomainValidation);
  Assert.AreEqual(1, FRoles.Items.Count);
end;

procedure TManagementTests.PreferencesRequireActorAndValidate;
var Anonymous: TAdministration; Value: TPreferencesDto;
begin
  Anonymous := BuildAdmin(AnonymousIdentity);
  try
    Value.ThemeMode := 'dark'; Value.Palette := 'graphite';
    Assert.WillRaise(procedure begin Anonymous.SavePreferences(Value) end, EAuthentication);
    Assert.WillRaise(procedure begin Anonymous.Preferences end, EAuthentication);
  finally Anonymous.Free end;
  Value.ThemeMode := 'neon'; Value.Palette := 'sage-green';
  Assert.WillRaise(procedure begin FAdmin.SavePreferences(Value) end, EDomainValidation);
  Value.ThemeMode := 'dark'; Value.Palette := 'unknown';
  Assert.WillRaise(procedure begin FAdmin.SavePreferences(Value) end, EDomainValidation);
end;

procedure TManagementTests.PreferencesRoundTrip;
var Value, Loaded: TPreferencesDto;
begin
  Value := FAdmin.Preferences;
  Assert.AreEqual('light', Value.ThemeMode);
  Assert.AreEqual('sage-green', Value.Palette);
  Value.ThemeMode := 'dark'; Value.Palette := 'burgundy';
  FAdmin.SavePreferences(Value);
  Loaded := FAdmin.Preferences;
  Assert.AreEqual('dark', Loaded.ThemeMode);
  Assert.AreEqual('burgundy', Loaded.Palette);
end;

initialization
  TDUnitX.RegisterTestFixture(TManagementTests);
end.
