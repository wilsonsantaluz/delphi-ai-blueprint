unit Blueprint.Application.Identity.Logout;

// Use case: revoke the session that carried the bearer token.

interface

uses
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Identity.Sessions;

type
  TLogout = class
  private
    FSessions: ISessionRepository;
    FUnitOfWork: IUnitOfWork;
    FPasswords: IPasswordService;
  public
    constructor Create(const ASessions: ISessionRepository;
      const AUnitOfWork: IUnitOfWork; const APasswords: IPasswordService);
    procedure Execute(const AToken: string);
  end;

implementation

uses
  System.SysUtils;

constructor TLogout.Create(const ASessions: ISessionRepository;
  const AUnitOfWork: IUnitOfWork; const APasswords: IPasswordService);
begin
  inherited Create;
  if (ASessions = nil) or (AUnitOfWork = nil) or (APasswords = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FSessions := ASessions;
  FUnitOfWork := AUnitOfWork;
  FPasswords := APasswords;
end;

procedure TLogout.Execute(const AToken: string);
begin
  FUnitOfWork.BeginTransaction;
  try
    FSessions.Revoke(FPasswords.TokenHash(AToken));
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
end;

end.
