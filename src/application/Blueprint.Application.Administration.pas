unit Blueprint.Application.Administration;
interface
uses System.SysUtils, Blueprint.Domain.Ports, Blueprint.Domain.Management;
type
  TIdentityPolicy = class(TInterfacedObject, IAuthorization)
  private FIdentity: TIdentity;
  public
    constructor Create(const Identity: TIdentity);
    procedure Require(const Permission: string);
  end;
  TAdministration = class
  private
    FAccounts: IAccountRepository; FRoles: IRoleRepository;
    FSessions: ISessionRepository; FEvents: IObservabilityRepository;
    FCustomers: ICustomerQueries; FPreferences: IUserPreferencesRepository;
    FWork: IUnitOfWork; FIds: IIdGenerator; FAccess: IAuthorization;
    FPasswords: IPasswordService; FActor: string;
    procedure InTransaction(const Operation: TProc);
    procedure ValidateAccount(const Value: TAccountDto);
    procedure ValidateRole(const Value: TRoleDto);
  public
    constructor Create(const Accounts: IAccountRepository; const Roles: IRoleRepository;
      const Sessions: ISessionRepository; const Events: IObservabilityRepository;
      const Customers: ICustomerQueries; const Preferences: IUserPreferencesRepository;
      const Work: IUnitOfWork; const Ids: IIdGenerator; const Access: IAuthorization;
      const Passwords: IPasswordService; const Actor: string);
    function Users(const Q: TPageQuery; out Total: Integer): TArray<TAccountDto>;
    function Roles(const Q: TPageQuery; out Total: Integer): TArray<TRoleDto>;
    function CustomerList(const Q: TPageQuery; out Total: Integer): TArray<TCustomerDto>;
    function SaveUser(Value: TAccountDto; const Password: string; Expected: Integer): TAccountDto;
    procedure DeleteUser(const Id: string; Expected: Integer);
    function SaveRole(Value: TRoleDto; Expected: Integer): TRoleDto;
    procedure DeleteRole(const Id: string; Expected: Integer);
    function Audit(const Q: TPageQuery; out Total: Integer): TArray<TEventDto>;
    function Logs(const Q: TPageQuery; out Total: Integer): TArray<TLogDto>;
    function Dashboard: TDashboardDto;
    function Preferences: TPreferencesDto;
    function SavePreferences(const Value: TPreferencesDto): TPreferencesDto;
    procedure BootstrapAdmin(const Login, Password: string);
  end;
  TAuthentication = class
  private
    FAccounts: IAccountRepository; FSessions: ISessionRepository;
    FWork: IUnitOfWork; FPasswords: IPasswordService; FDummy: string;
  public
    constructor Create(const Accounts: IAccountRepository; const Sessions: ISessionRepository;
      const Work: IUnitOfWork; const Passwords: IPasswordService; const Dummy: string);
    function Login(const UserName, Password: string): TSessionDto;
    function Authenticate(const Token: string): TIdentity;
    procedure Logout(const Token: string);
  end;
implementation
uses System.DateUtils, Blueprint.Domain.Errors;
constructor TIdentityPolicy.Create(const Identity: TIdentity);
begin inherited Create; FIdentity := Identity end;
procedure TIdentityPolicy.Require(const Permission: string);
var P: string;
begin
  if FIdentity.UserId = '' then raise EAuthentication.Create('Authentication required.');
  for P in FIdentity.Permissions do if P = Permission then Exit;
  raise EPermissionDenied.Create('Permission denied.');
end;
constructor TAdministration.Create(const Accounts: IAccountRepository; const Roles: IRoleRepository;
  const Sessions: ISessionRepository; const Events: IObservabilityRepository;
  const Customers: ICustomerQueries; const Preferences: IUserPreferencesRepository;
  const Work: IUnitOfWork; const Ids: IIdGenerator; const Access: IAuthorization;
  const Passwords: IPasswordService; const Actor: string);
begin
  inherited Create; FAccounts := Accounts; FRoles := Roles; FSessions := Sessions;
  FEvents := Events; FCustomers := Customers; FPreferences := Preferences;
  FWork := Work; FIds := Ids; FAccess := Access; FPasswords := Passwords; FActor := Actor;
end;
procedure TAdministration.InTransaction(const Operation: TProc);
begin
  FWork.BeginTransaction;
  try Operation(); FWork.Commit except FWork.Rollback; raise end;
end;
procedure TAdministration.ValidateAccount(const Value: TAccountDto);
var Role: TRoleDto; Id: string;
begin
  if (Trim(Value.Login) = '') or (Length(Value.Login) > 100) or
    (Trim(Value.DisplayName) = '') or (Length(Value.DisplayName) > 120) then
    raise EDomainValidation.Create('Login and display name are required and must fit their limits.');
  for Id in Value.RoleIds do if not FRoles.Find(Id, Role) then
    raise EDomainValidation.Create('Unknown role.');
end;
procedure TAdministration.ValidateRole(const Value: TRoleDto);
var P, Allowed: string; Found: Boolean;
begin
  if (Trim(Value.Code) = '') or (Length(Value.Code) > 80) or
    (Trim(Value.DisplayName) = '') or (Length(Value.DisplayName) > 120) then
    raise EDomainValidation.Create('Role code and display name are required.');
  for P in Value.Permissions do begin
    Found := False;
    for Allowed in PermissionNames do if P = Allowed then Found := True;
    if not Found then raise EDomainValidation.Create('Unknown permission.');
  end;
end;
function TAdministration.Users(const Q: TPageQuery; out Total: Integer): TArray<TAccountDto>;
var Items: TArray<TAccountDto>; Count: Integer;
begin
  FAccess.Require('users.manage'); Q.Validate;
  InTransaction(procedure begin Items := FAccounts.List(Q, Count) end);
  Result := Items; Total := Count;
end;
function TAdministration.Roles(const Q: TPageQuery; out Total: Integer): TArray<TRoleDto>;
var Items: TArray<TRoleDto>; Count: Integer;
begin
  FAccess.Require('roles.manage'); Q.Validate;
  InTransaction(procedure begin Items := FRoles.List(Q, Count) end);
  Result := Items; Total := Count;
end;
function TAdministration.CustomerList(const Q: TPageQuery; out Total: Integer): TArray<TCustomerDto>;
var Items: TArray<TCustomerDto>; Count: Integer;
begin
  FAccess.Require('customers.read'); Q.Validate;
  InTransaction(procedure begin Items := FCustomers.List(Q, Count) end);
  Result := Items; Total := Count;
end;
function TAdministration.SaveUser(Value: TAccountDto; const Password: string; Expected: Integer): TAccountDto;
var Hash: string; Old: TAccountDto;
begin
  FAccess.Require('users.manage');
  Hash := ''; if Password <> '' then Hash := FPasswords.Hash(Password);
  if Value.Id = '' then begin
    Value.Id := FIds.NewId; Value.Version := 1;
    if Hash = '' then raise EDomainValidation.Create('Password required for a new user.');
  end else begin
    if Expected < 1 then raise EDomainValidation.Create('Expected version required.');
    if Value.Id = FActor then raise EDomainValidation.Create('Use another administrator to change your account.');
    Value.Version := Expected + 1;
  end;
  InTransaction(procedure begin
    ValidateAccount(Value);
    if Value.Version = 1 then FAccounts.Insert(Value, Hash)
    else begin
      if not FAccounts.Find(Value.Id, Old) then raise EResourceNotFound.Create('User not found.');
      if not FAccounts.Update(Value, Hash, Expected) then raise EResourceVersion.Create('User was modified.');
      FSessions.RevokeUser(Value.Id);
    end;
    FEvents.Audit('users.saved', 'users', Value.Id);
  end);
  Result := Value;
end;
procedure TAdministration.DeleteUser(const Id: string; Expected: Integer);
var Old: TAccountDto;
begin
  FAccess.Require('users.manage');
  if Id = FActor then raise EDomainValidation.Create('Cannot delete your current account.');
  InTransaction(procedure begin
    if not FAccounts.Find(Id, Old) then raise EResourceNotFound.Create('User not found.');
    if not FAccounts.Delete(Id, Expected) then raise EResourceVersion.Create('User was modified.');
    FEvents.Audit('users.deleted', 'users', Id);
  end);
end;
function TAdministration.SaveRole(Value: TRoleDto; Expected: Integer): TRoleDto;
var Old: TRoleDto;
begin
  FAccess.Require('roles.manage');
  if Value.Id = '' then begin Value.Id := FIds.NewId; Value.Version := 1 end
  else begin
    if Expected < 1 then raise EDomainValidation.Create('Expected version required.');
    Value.Version := Expected + 1;
  end;
  InTransaction(procedure begin
    ValidateRole(Value);
    if Value.Code = 'administrator' then raise EDomainValidation.Create('The built-in administrator role is protected.');
    if Value.Version = 1 then FRoles.Insert(Value)
    else begin
      if not FRoles.Find(Value.Id, Old) then raise EResourceNotFound.Create('Role not found.');
      if Old.Code = 'administrator' then raise EDomainValidation.Create('The built-in administrator role is protected.');
      if not FRoles.Update(Value, Expected) then raise EResourceVersion.Create('Role was modified.');
    end;
    FEvents.Audit('roles.saved', 'roles', Value.Id);
  end);
  Result := Value;
end;
procedure TAdministration.DeleteRole(const Id: string; Expected: Integer);
var Old: TRoleDto;
begin
  FAccess.Require('roles.manage');
  InTransaction(procedure begin
    if not FRoles.Find(Id, Old) then raise EResourceNotFound.Create('Role not found.');
    if Old.Code = 'administrator' then raise EDomainValidation.Create('The built-in administrator role is protected.');
    if not FRoles.Delete(Id, Expected) then raise EResourceVersion.Create('Role was modified.');
    FEvents.Audit('roles.deleted', 'roles', Id);
  end);
end;
function TAdministration.Audit(const Q: TPageQuery; out Total: Integer): TArray<TEventDto>;
var Items: TArray<TEventDto>; Count: Integer;
begin
  FAccess.Require('audit.read'); Q.Validate;
  InTransaction(procedure begin Items := FEvents.AuditList(Q, Count) end);
  Result := Items; Total := Count;
end;
function TAdministration.Logs(const Q: TPageQuery; out Total: Integer): TArray<TLogDto>;
var Items: TArray<TLogDto>; Count: Integer;
begin
  FAccess.Require('logs.read'); Q.Validate;
  InTransaction(procedure begin Items := FEvents.LogList(Q, Count) end);
  Result := Items; Total := Count;
end;
function TAdministration.Dashboard: TDashboardDto;
var Value: TDashboardDto;
begin
  FAccess.Require('dashboard.read');
  InTransaction(procedure begin Value := FEvents.Dashboard end); Result := Value;
end;
function TAdministration.Preferences: TPreferencesDto;
var Value: TPreferencesDto;
begin
  if FActor = '' then raise EAuthentication.Create('Authentication required.');
  Value.ThemeMode := 'light'; Value.Palette := 'sage-green';
  InTransaction(procedure begin FPreferences.Get(FActor, Value) end);
  Result := Value;
end;
function TAdministration.SavePreferences(const Value: TPreferencesDto): TPreferencesDto;
var Saved: TPreferencesDto;
begin
  if FActor = '' then raise EAuthentication.Create('Authentication required.');
  if (Value.ThemeMode <> 'light') and (Value.ThemeMode <> 'dark') then
    raise EDomainValidation.Create('Theme mode must be light or dark.');
  if (Value.Palette <> 'sage-green') and (Value.Palette <> 'rhema-teal') and
    (Value.Palette <> 'ocean-blue') and (Value.Palette <> 'graphite') and
    (Value.Palette <> 'burgundy') and (Value.Palette <> 'windows-modern') and
    (Value.Palette <> 'glow') then
    raise EDomainValidation.Create('Unsupported palette.');
  Saved := Value;
  InTransaction(procedure begin FPreferences.Save(FActor, Saved) end);
  Result := Saved;
end;
procedure TAdministration.BootstrapAdmin(const Login, Password: string);
var User: TAccountDto; Role: TRoleDto; Hash: string;
begin
  // Called by a local CLI command only, never registered as an HTTP route.
  Hash := FPasswords.Hash(Password);
  User.Id := FIds.NewId; User.Login := Trim(Login); User.DisplayName := 'Administrator';
  User.Active := True; User.Version := 1;
  Role.Id := FIds.NewId; Role.Code := 'administrator'; Role.DisplayName := 'Administrator';
  Role.Version := 1; Role.Permissions := PermissionNames; User.RoleIds := [Role.Id];
  InTransaction(procedure begin
    if FAccounts.Count <> 0 then raise EDomainValidation.Create('Bootstrap requires an empty users table.');
    FRoles.Insert(Role); ValidateAccount(User); FAccounts.Insert(User, Hash);
    FEvents.Audit('users.bootstrapped', 'users', User.Id);
  end);
end;
constructor TAuthentication.Create(const Accounts: IAccountRepository; const Sessions: ISessionRepository;
  const Work: IUnitOfWork; const Passwords: IPasswordService; const Dummy: string);
begin inherited Create; FAccounts := Accounts; FSessions := Sessions; FWork := Work; FPasswords := Passwords; FDummy := Dummy end;
function TAuthentication.Login(const UserName, Password: string): TSessionDto;
var Account, Current: TAccountDto; StoredHash: string; Found, Verified: Boolean;
begin
  // Reject oversized credentials before they reach the database: no column can
  // hold them, and a client must not be able to provoke a storage error.
  if (Length(UserName) > 100) or (Length(Password) > 256) then
    raise EAuthentication.Create('Invalid credentials.');
  FWork.BeginTransaction;
  try Found := FAccounts.Credentials(UserName, Account, StoredHash); FWork.Commit
  except FWork.Rollback; raise end;
  if not Found then StoredHash := FDummy;
  Verified := FPasswords.Verify(Password, StoredHash);
  if not Found or not Verified or not Account.Active then raise EAuthentication.Create('Invalid credentials.');
  Result.Token := FPasswords.NewToken;
  Result.ExpiresAt := IncHour(TTimeZone.Local.ToUniversalTime(Now), 8);
  FWork.BeginTransaction;
  try
    if not FAccounts.Find(Account.Id, Current) or not Current.Active or (Current.Version <> Account.Version) then
      raise EAuthentication.Create('Invalid credentials.');
    Result.Identity.UserId := Current.Id; Result.Identity.DisplayName := Current.DisplayName;
    Result.Identity.Permissions := FAccounts.Permissions(Current.Id);
    FSessions.Insert(FPasswords.TokenHash(Result.Token), Current.Id, Result.ExpiresAt);
    FWork.Commit;
  except FWork.Rollback; raise end;
end;
function TAuthentication.Authenticate(const Token: string): TIdentity;
begin
  if Length(Token) <> 64 then raise EAuthentication.Create('Authentication required.');
  FWork.BeginTransaction;
  try
    if not FSessions.Find(FPasswords.TokenHash(Token), TTimeZone.Local.ToUniversalTime(Now), Result) then
      raise EAuthentication.Create('Session expired or revoked.');
    FWork.Commit;
  except FWork.Rollback; raise end;
end;
procedure TAuthentication.Logout(const Token: string);
begin
  FWork.BeginTransaction;
  try FSessions.Revoke(FPasswords.TokenHash(Token)); FWork.Commit except FWork.Rollback; raise end;
end;
end.
