unit Blueprint.Application.Identity.Authenticate;

// Use case: resolve a bearer token to its identity. Tokens are compared by
// hash, and expired or revoked sessions are rejected.

interface

uses
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Core.Identity,
  Blueprint.Domain.Identity.Sessions;

type
  TAuthenticate = class
  private
    FSessions: ISessionRepository;
    FUnitOfWork: IUnitOfWork;
    FPasswords: IPasswordService;
  public
    constructor Create(const ASessions: ISessionRepository;
      const AUnitOfWork: IUnitOfWork; const APasswords: IPasswordService);
    function Execute(const AToken: string): TIdentity;
  end;

implementation

uses
  System.SysUtils,
  System.DateUtils,
  Blueprint.Domain.Core.Errors;

constructor TAuthenticate.Create(const ASessions: ISessionRepository;
  const AUnitOfWork: IUnitOfWork; const APasswords: IPasswordService);
begin
  inherited Create;
  if (ASessions = nil) or (AUnitOfWork = nil) or (APasswords = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FSessions := ASessions;
  FUnitOfWork := AUnitOfWork;
  FPasswords := APasswords;
end;

function TAuthenticate.Execute(const AToken: string): TIdentity;
begin
  if Length(AToken) <> 64 then
    raise EAuthentication.Create('Authentication required.');
  FUnitOfWork.BeginTransaction;
  try
    if not FSessions.Find(FPasswords.TokenHash(AToken),
      TTimeZone.Local.ToUniversalTime(Now), Result) then
      raise EAuthentication.Create('Session expired or revoked.');
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
end;

end.
