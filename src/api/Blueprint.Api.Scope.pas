unit Blueprint.Api.Scope;

// Per-HTTP-request composition. Every request owns one FireDAC connection and
// one transaction boundary; nothing here is shared with another worker thread.

interface

uses
  System.SysUtils,
  Blueprint.Domain.Ports, Blueprint.Domain.Management,
  Blueprint.Application.Administration, Blueprint.Application.Customers,
  Blueprint.Infrastructure.Persistence, Blueprint.Infrastructure.Management,
  Blueprint.Infrastructure.Passwords;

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
    FEvents: IObservabilityRepository;
    FCustomerQueries: ICustomerQueries;
    FPreferences: IUserPreferencesRepository;
    FPasswords: IPasswordService;
    FAccess: IAuthorization;
    FAuthentication: TAuthentication;
    FAdministration: TAdministration;
    FCustomers: TCustomersUseCase;
  public
    constructor Create(const AConnectionName, AToken, ACorrelationId: string);
    destructor Destroy; override;
    procedure Authenticate;
    // Used only by the local bootstrap command, which has no signed-in user.
    procedure SetBootstrapActor;
    function Auth: TAuthentication;
    function Admin: TAdministration;
    function Customers: TCustomersUseCase;
    function Events: IObservabilityRepository;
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

implementation

uses
  System.SyncObjs;

var
  GDummyHash: string = '';
  GDummyLock: TCriticalSection;

function DummyPasswordHash: string;
var Passwords: IPasswordService;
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
  FEvents := TObservabilityRepository.Create(FPersistence);
  FCustomerQueries := TCustomerQueries.Create(FPersistence);
  FPreferences := TUserPreferencesRepository.Create(FPersistence);
  FPasswords := TWindowsPasswordService.Create;
  FAccess := TIdentityPolicy.Create(FIdentity);
  FAuthentication := TAuthentication.Create(FAccounts, FSessions, FPersistence,
    FPasswords, DummyPasswordHash);
end;

destructor TApiScope.Destroy;
begin
  FreeAndNil(FCustomers);
  FreeAndNil(FAdministration);
  FreeAndNil(FAuthentication);
  FAccess := nil;
  FPreferences := nil;
  FCustomerQueries := nil;
  FEvents := nil;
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
  if FToken = '' then raise EAuthentication.Create('Authentication required.');
  FIdentity := FAuthentication.Authenticate(FToken);
  FPersistence.SetActor(FIdentity.UserId);
  FAccess := TIdentityPolicy.Create(FIdentity);
  FreeAndNil(FAdministration);
end;

procedure TApiScope.SetBootstrapActor;
begin
  // A fixed, non-user UUID keeps audit rows queryable without inventing a
  // login before the first administrator exists.
  FPersistence.SetActor('00000000-0000-0000-0000-000000000000');
end;

function TApiScope.Auth: TAuthentication;
begin
  Result := FAuthentication;
end;

function TApiScope.Admin: TAdministration;
begin
  if FAdministration = nil then
    FAdministration := TAdministration.Create(FAccounts, FRoles, FSessions,
      FEvents, FCustomerQueries, FPreferences, FPersistence, FPersistence,
      FAccess, FPasswords, FIdentity.UserId);
  Result := FAdministration;
end;

function TApiScope.Customers: TCustomersUseCase;
begin
  if FCustomers = nil then
    FCustomers := TCustomersUseCase.Create(FPersistence, FPersistence,
      FPersistence, FAccess, FPersistence);
  Result := FCustomers;
end;

function TApiScope.Events: IObservabilityRepository;
begin
  Result := FEvents;
end;

procedure TApiScope.LogEvent(const ALevel, AEvent, AMessage: string);
begin
  try
    FPersistence.BeginTransaction;
    try
      FEvents.Log(ALevel, AEvent, AMessage);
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
