unit Blueprint.Api.Identity.Module;

// Composition of the Identity use cases (login, logout, bearer token
// authentication) from the request context. Registration point: may name
// infrastructure. Factories return use cases owned by the caller.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Identity.Login,
  Blueprint.Application.Identity.Logout;

type
  TIdentityModule = class sealed
  public
    class function Login(const ARequest: TApiRequestContext): TLogin; static;
    class function Logout(const ARequest: TApiRequestContext): TLogout; static;
    // Resolves the bearer token, records the user as the persistence actor
    // and signs the request in. Raises EAuthentication for an invalid token.
    class procedure Authenticate(const ARequest: TApiRequestContext); static;
  end;

implementation

uses
  System.SyncObjs,
  Blueprint.Domain.Core.Identity,
  Blueprint.Domain.Core.Errors,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Application.Identity.Authenticate,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Identity.Passwords,
  Blueprint.Infrastructure.Identity.Repository,
  Blueprint.Infrastructure.Users.Repository;

var
  // Process lifetime: one dummy hash keeps failed logins as expensive as valid
  // ones without hashing a fresh dummy on every request.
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

class function TIdentityModule.Login(const ARequest: TApiRequestContext): TLogin;
var
  Data: TRequestPersistence;
  Accounts: IAccountRepository;
  Sessions: ISessionRepository;
  Passwords: IPasswordService;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Accounts := TAccountRepository.Create(Data);
  Sessions := TSessionRepository.Create(Data);
  Passwords := TWindowsPasswordService.Create;
  Result := TLogin.Create(Accounts, Sessions, Data, Passwords, DummyPasswordHash);
end;

class function TIdentityModule.Logout(const ARequest: TApiRequestContext): TLogout;
var
  Data: TRequestPersistence;
  Sessions: ISessionRepository;
  Passwords: IPasswordService;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Sessions := TSessionRepository.Create(Data);
  Passwords := TWindowsPasswordService.Create;
  Result := TLogout.Create(Sessions, Data, Passwords);
end;

class procedure TIdentityModule.Authenticate(const ARequest: TApiRequestContext);
var
  Data: TRequestPersistence;
  Sessions: ISessionRepository;
  Passwords: IPasswordService;
  UseCase: TAuthenticate;
  Identity: TIdentity;
begin
  if ARequest.Token = '' then
    raise EAuthentication.Create('Authentication required.');
  Data := RequestPersistenceOf(ARequest.Persistence);
  Sessions := TSessionRepository.Create(Data);
  Passwords := TWindowsPasswordService.Create;
  UseCase := TAuthenticate.Create(Sessions, Data, Passwords);
  try
    Identity := UseCase.Execute(ARequest.Token);
  finally
    UseCase.Free;
  end;
  Data.SetActor(Identity.UserId);
  ARequest.SignIn(Identity);
end;

initialization
  GDummyLock := TCriticalSection.Create;

finalization
  GDummyLock.Free;

end.
