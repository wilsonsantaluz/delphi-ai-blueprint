unit Blueprint.Api.Scope;

// Per-HTTP-request composition. Every request owns one FireDAC connection and
// one transaction boundary; nothing here is shared with another worker thread.
// The scope is UI-agnostic and exposes only one explicit use case per getter.

interface

uses
  System.SysUtils,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Core.Identity,
  Blueprint.Domain.Core.Errors,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Domain.Preferences.Repository,
  Blueprint.Domain.Audit.Events,
  Blueprint.Domain.Logs.SystemLog,
  Blueprint.Domain.Dashboard.Counts,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Identity.Authenticate,
  Blueprint.Application.Identity.Login,
  Blueprint.Application.Identity.Logout,
  Blueprint.Application.Bootstrap.BootstrapAdministrator,
  Blueprint.Application.Customers.CreateCustomer,
  Blueprint.Application.Customers.UpdateCustomer,
  Blueprint.Application.Customers.DeleteCustomer,
  Blueprint.Application.Customers.GetCustomer,
  Blueprint.Application.Customers.ListCustomers,
  Blueprint.Application.Users.CreateUser,
  Blueprint.Application.Users.UpdateUser,
  Blueprint.Application.Users.DeleteUser,
  Blueprint.Application.Users.ListUsers,
  Blueprint.Application.Roles.CreateRole,
  Blueprint.Application.Roles.UpdateRole,
  Blueprint.Application.Roles.DeleteRole,
  Blueprint.Application.Roles.ListRoles,
  Blueprint.Application.Audit.ListAuditEvents,
  Blueprint.Application.Logs.ListSystemLogs,
  Blueprint.Application.Dashboard.GetDashboard,
  Blueprint.Application.Preferences.GetPreferences,
  Blueprint.Application.Preferences.SavePreferences,
  Blueprint.Infrastructure.Persistence,
  Blueprint.Infrastructure.Management,
  Blueprint.Infrastructure.Passwords,
  Dext.Web.Interfaces;

type
  TApiScope = class
  private
    FConnectionName: string;
    FCorrelationId: string;
    FToken: string;
    FIdentity: TIdentity;
    FPersistence: TRequestPersistence;
    FKeepAlive: IUnitOfWork;
    FAccounts: IAccountRepository;
    FRoles: IRoleRepository;
    FSessions: ISessionRepository;
    FAuditEvents: IAuditEventQueries;
    FSystemLogs: ISystemLogRepository;
    FDashboard: IDashboardQueries;
    FCustomerQueries: ICustomerQueries;
    FPreferences: IUserPreferencesRepository;
    FPasswords: IPasswordService;
    FAccess: IIdentityPolicy;
    FAuthenticate: TAuthenticate;
    FLogin: TLogin;
    FLogout: TLogout;
    FCreateCustomer: TCreateCustomer;
    FUpdateCustomer: TUpdateCustomer;
    FDeleteCustomer: TDeleteCustomer;
    FGetCustomer: TGetCustomer;
    FListCustomers: TListCustomers;
    FCreateUser: TCreateUser;
    FUpdateUser: TUpdateUser;
    FDeleteUser: TDeleteUser;
    FListUsers: TListUsers;
    FCreateRole: TCreateRole;
    FUpdateRole: TUpdateRole;
    FDeleteRole: TDeleteRole;
    FListRoles: TListRoles;
    FListAuditEvents: TListAuditEvents;
    FListSystemLogs: TListSystemLogs;
    FGetDashboard: TGetDashboard;
    FGetPreferences: TGetPreferences;
    FSavePreferences: TSavePreferences;
  public
    constructor Create(const AConnectionName, AToken, ACorrelationId: string);
    destructor Destroy; override;
    procedure Authenticate;
    // Used only by the local bootstrap command, which has no signed-in user.
    procedure SetBootstrapActor;
    function Bootstrap: TBootstrapAdministrator;
    function AuthenticateToken: TAuthenticate;
    function Login: TLogin;
    function Logout: TLogout;
    function CreateCustomer: TCreateCustomer;
    function UpdateCustomer: TUpdateCustomer;
    function DeleteCustomer: TDeleteCustomer;
    function GetCustomer: TGetCustomer;
    function ListCustomers: TListCustomers;
    function CreateUser: TCreateUser;
    function UpdateUser: TUpdateUser;
    function DeleteUser: TDeleteUser;
    function ListUsers: TListUsers;
    function CreateRole: TCreateRole;
    function UpdateRole: TUpdateRole;
    function DeleteRole: TDeleteRole;
    function ListRoles: TListRoles;
    function ListAuditEvents: TListAuditEvents;
    function ListSystemLogs: TListSystemLogs;
    function GetDashboard: TGetDashboard;
    function GetPreferences: TGetPreferences;
    function SavePreferences: TSavePreferences;
    // Best-effort technical log row in its own transaction; never raises.
    procedure LogEvent(const ALevel, AEvent, AMessage: string);
    // Best-effort technical log for a failed request; never raises.
    procedure LogError(const AEvent, AMessage: string);
    property Identity: TIdentity read FIdentity;
    property Token: string read FToken;
    property CorrelationId: string read FCorrelationId;
  end;

// A single process-wide dummy hash keeps failed logins as expensive as valid
// ones without hashing a fresh dummy on every request.
function DummyPasswordHash: string;

const
  ScopeKey = 'blueprint.scope';

function ScopeOf(AContext: IHttpContext): TApiScope;
procedure SetScopeOf(AContext: IHttpContext; AScope: TApiScope);
procedure ClearScopeOf(AContext: IHttpContext);

implementation

uses
  System.SyncObjs, System.Rtti;

var
  GDummyHash: string = '';
  GDummyLock: TCriticalSection;

function DummyPasswordHash: string;
var
  Passwords: IPasswordService;
begin
  if GDummyHash = '' then
  begin
    GDummyLock.Enter;
    try
      if GDummyHash = '' then
      begin
        Passwords := TWindowsPasswordService.Create;
        GDummyHash := Passwords.Hash('blueprint-dummy-credential');
      end;
    finally
      GDummyLock.Leave;
    end;
  end;
  Result := GDummyHash;
end;

function ScopeOf(AContext: IHttpContext): TApiScope;
var
  Value: TValue;
begin
  Result := nil;
  if (AContext = nil) or (AContext.Items = nil) then
    Exit;
  if AContext.Items.TryGetValue(ScopeKey, Value) and Value.IsObject then
    Result := TApiScope(Value.AsObject);
end;

procedure SetScopeOf(AContext: IHttpContext; AScope: TApiScope);
begin
  AContext.Items.AddOrSetValue(ScopeKey, TValue.From<TObject>(AScope));
end;

procedure ClearScopeOf(AContext: IHttpContext);
begin
  AContext.Items.Remove(ScopeKey);
end;

constructor TApiScope.Create(const AConnectionName, AToken, ACorrelationId: string);
begin
  inherited Create;
  FConnectionName := AConnectionName;
  FToken := AToken;
  FCorrelationId := ACorrelationId;
  FPersistence := TRequestPersistence.Create(AConnectionName, '', ACorrelationId);
  FKeepAlive := FPersistence;
  FAccounts := TAccountRepository.Create(FPersistence);
  FRoles := TRoleRepository.Create(FPersistence);
  FSessions := TSessionRepository.Create(FPersistence);
  FAuditEvents := TAuditEventQueries.Create(FPersistence);
  FSystemLogs := TSystemLogRepository.Create(FPersistence);
  FDashboard := TDashboardQueries.Create(FPersistence);
  FCustomerQueries := TCustomerQueries.Create(FPersistence);
  FPreferences := TUserPreferencesRepository.Create(FPersistence);
  FPasswords := TWindowsPasswordService.Create;
  FAccess := TIdentityPolicy.Create(FIdentity);
  FAuthenticate := TAuthenticate.Create(FSessions, FPersistence, FPasswords);
end;

destructor TApiScope.Destroy;
begin
  FreeAndNil(FSavePreferences);
  FreeAndNil(FGetPreferences);
  FreeAndNil(FGetDashboard);
  FreeAndNil(FListSystemLogs);
  FreeAndNil(FListAuditEvents);
  FreeAndNil(FListRoles);
  FreeAndNil(FDeleteRole);
  FreeAndNil(FUpdateRole);
  FreeAndNil(FCreateRole);
  FreeAndNil(FListUsers);
  FreeAndNil(FDeleteUser);
  FreeAndNil(FUpdateUser);
  FreeAndNil(FCreateUser);
  FreeAndNil(FListCustomers);
  FreeAndNil(FGetCustomer);
  FreeAndNil(FDeleteCustomer);
  FreeAndNil(FUpdateCustomer);
  FreeAndNil(FCreateCustomer);
  FreeAndNil(FLogout);
  FreeAndNil(FLogin);
  FreeAndNil(FAuthenticate);
  FAccess := nil;
  FPreferences := nil;
  FCustomerQueries := nil;
  FDashboard := nil;
  FSystemLogs := nil;
  FAuditEvents := nil;
  FSessions := nil;
  FRoles := nil;
  FAccounts := nil;
  FPasswords := nil;
  // Releasing the last interface reference destroys the persistence owner.
  FKeepAlive := nil;
  inherited;
end;

procedure TApiScope.Authenticate;
begin
  if FToken = '' then
    raise EAuthentication.Create('Authentication required.');
  FIdentity := FAuthenticate.Execute(FToken);
  FPersistence.SetActor(FIdentity.UserId);
  FAccess := TIdentityPolicy.Create(FIdentity);
end;

procedure TApiScope.SetBootstrapActor;
begin
  // A fixed, non-user UUID keeps audit rows queryable without inventing a
  // login before the first administrator exists.
  FPersistence.SetActor('00000000-0000-0000-0000-000000000000');
end;

function TApiScope.Bootstrap: TBootstrapAdministrator;
begin
  Result := TBootstrapAdministrator.Create(FAccounts, FRoles, FPersistence,
    FPersistence, FPasswords, FPersistence);
end;

function TApiScope.AuthenticateToken: TAuthenticate;
begin
  Result := FAuthenticate;
end;

function TApiScope.Login: TLogin;
begin
  if FLogin = nil then
    FLogin := TLogin.Create(FAccounts, FSessions, FPersistence, FPasswords,
      DummyPasswordHash);
  Result := FLogin;
end;

function TApiScope.Logout: TLogout;
begin
  if FLogout = nil then
    FLogout := TLogout.Create(FSessions, FPersistence, FPasswords);
  Result := FLogout;
end;

function TApiScope.CreateCustomer: TCreateCustomer;
begin
  if FCreateCustomer = nil then
    FCreateCustomer := TCreateCustomer.Create(FPersistence, FPersistence,
      FPersistence, FAccess, FPersistence);
  Result := FCreateCustomer;
end;

function TApiScope.UpdateCustomer: TUpdateCustomer;
begin
  if FUpdateCustomer = nil then
    FUpdateCustomer := TUpdateCustomer.Create(FPersistence, FPersistence,
      FAccess, FPersistence);
  Result := FUpdateCustomer;
end;

function TApiScope.DeleteCustomer: TDeleteCustomer;
begin
  if FDeleteCustomer = nil then
    FDeleteCustomer := TDeleteCustomer.Create(FPersistence, FPersistence,
      FAccess, FPersistence);
  Result := FDeleteCustomer;
end;

function TApiScope.GetCustomer: TGetCustomer;
begin
  if FGetCustomer = nil then
    FGetCustomer := TGetCustomer.Create(FPersistence, FPersistence, FAccess);
  Result := FGetCustomer;
end;

function TApiScope.ListCustomers: TListCustomers;
begin
  if FListCustomers = nil then
    FListCustomers := TListCustomers.Create(FCustomerQueries, FPersistence,
      FAccess);
  Result := FListCustomers;
end;

function TApiScope.CreateUser: TCreateUser;
begin
  if FCreateUser = nil then
    FCreateUser := TCreateUser.Create(FAccounts, FRoles, FPersistence,
      FPersistence, FAccess, FPasswords, FPersistence);
  Result := FCreateUser;
end;

function TApiScope.UpdateUser: TUpdateUser;
begin
  if FUpdateUser = nil then
    FUpdateUser := TUpdateUser.Create(FAccounts, FRoles, FSessions,
      FPersistence, FAccess, FPasswords, FPersistence);
  Result := FUpdateUser;
end;

function TApiScope.DeleteUser: TDeleteUser;
begin
  if FDeleteUser = nil then
    FDeleteUser := TDeleteUser.Create(FAccounts, FPersistence, FAccess, FPersistence);
  Result := FDeleteUser;
end;

function TApiScope.ListUsers: TListUsers;
begin
  if FListUsers = nil then
    FListUsers := TListUsers.Create(FAccounts, FPersistence, FAccess);
  Result := FListUsers;
end;

function TApiScope.CreateRole: TCreateRole;
begin
  if FCreateRole = nil then
    FCreateRole := TCreateRole.Create(FRoles, FPersistence, FPersistence,
      FAccess, FPersistence);
  Result := FCreateRole;
end;

function TApiScope.UpdateRole: TUpdateRole;
begin
  if FUpdateRole = nil then
    FUpdateRole := TUpdateRole.Create(FRoles, FPersistence, FAccess, FPersistence);
  Result := FUpdateRole;
end;

function TApiScope.DeleteRole: TDeleteRole;
begin
  if FDeleteRole = nil then
    FDeleteRole := TDeleteRole.Create(FRoles, FPersistence, FAccess, FPersistence);
  Result := FDeleteRole;
end;

function TApiScope.ListRoles: TListRoles;
begin
  if FListRoles = nil then
    FListRoles := TListRoles.Create(FRoles, FPersistence, FAccess);
  Result := FListRoles;
end;

function TApiScope.ListAuditEvents: TListAuditEvents;
begin
  if FListAuditEvents = nil then
    FListAuditEvents := TListAuditEvents.Create(FAuditEvents, FPersistence, FAccess);
  Result := FListAuditEvents;
end;

function TApiScope.ListSystemLogs: TListSystemLogs;
begin
  if FListSystemLogs = nil then
    FListSystemLogs := TListSystemLogs.Create(FSystemLogs, FPersistence, FAccess);
  Result := FListSystemLogs;
end;

function TApiScope.GetDashboard: TGetDashboard;
begin
  if FGetDashboard = nil then
    FGetDashboard := TGetDashboard.Create(FDashboard, FPersistence, FAccess);
  Result := FGetDashboard;
end;

function TApiScope.GetPreferences: TGetPreferences;
begin
  if FGetPreferences = nil then
    FGetPreferences := TGetPreferences.Create(FPreferences, FPersistence, FAccess);
  Result := FGetPreferences;
end;

function TApiScope.SavePreferences: TSavePreferences;
begin
  if FSavePreferences = nil then
    FSavePreferences := TSavePreferences.Create(FPreferences, FPersistence,
      FAccess);
  Result := FSavePreferences;
end;

procedure TApiScope.LogEvent(const ALevel, AEvent, AMessage: string);
begin
  try
    FPersistence.BeginTransaction;
    try
      FSystemLogs.Write(ALevel, AEvent, AMessage);
      FPersistence.Commit;
    except
      FPersistence.Rollback;
    end;
  except
    // Diagnostics must never replace the response to the client.
  end;
end;

procedure TApiScope.LogError(const AEvent, AMessage: string);
begin
  LogEvent('ERROR', AEvent, AMessage);
end;

initialization
  GDummyLock := TCriticalSection.Create;

finalization
  GDummyLock.Free;

end.
