unit Blueprint.Application.Identity.Login;

// Use case: verify credentials and issue a session token. Oversized
// credentials are rejected before they reach the database, and an unknown
// login still runs a dummy hash comparison.

interface

uses
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Application.Identity.Types;

type
  TLogin = class
  private
    FAccounts: IAccountRepository;
    FSessions: ISessionRepository;
    FUnitOfWork: IUnitOfWork;
    FPasswords: IPasswordService;
    FDummyHash: string;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const ASessions: ISessionRepository; const AUnitOfWork: IUnitOfWork;
      const APasswords: IPasswordService; const ADummyHash: string);
    function Execute(const AInput: TLoginInput): TLoginResult;
  end;

implementation

uses
  System.SysUtils,
  System.DateUtils,
  Blueprint.Domain.Core.Errors;

constructor TLogin.Create(const AAccounts: IAccountRepository;
  const ASessions: ISessionRepository; const AUnitOfWork: IUnitOfWork;
  const APasswords: IPasswordService; const ADummyHash: string);
begin
  inherited Create;
  if (AAccounts = nil) or (ASessions = nil) or (AUnitOfWork = nil) or
     (APasswords = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FAccounts := AAccounts;
  FSessions := ASessions;
  FUnitOfWork := AUnitOfWork;
  FPasswords := APasswords;
  FDummyHash := ADummyHash;
end;

function TLogin.Execute(const AInput: TLoginInput): TLoginResult;
var
  Account, Current: TAccount;
  StoredHash: string;
  Found, Verified: Boolean;
begin
  // Reject oversized credentials before they reach the database: no column can
  // hold them, and a client must not be able to provoke a storage error.
  if (Length(AInput.Login) > 100) or (Length(AInput.Password) > 256) then
    raise EAuthentication.Create('Invalid credentials.');
  FUnitOfWork.BeginTransaction;
  try
    Found := FAccounts.Credentials(AInput.Login, Account, StoredHash);
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
  if not Found then
    StoredHash := FDummyHash;
  Verified := FPasswords.Verify(AInput.Password, StoredHash);
  if not Found or not Verified or not Account.Active then
    raise EAuthentication.Create('Invalid credentials.');
  Result.Token := FPasswords.NewToken;
  Result.ExpiresAt := IncHour(TTimeZone.Local.ToUniversalTime(Now), 8);
  FUnitOfWork.BeginTransaction;
  try
    if not FAccounts.Find(Account.Id, Current) or not Current.Active or
       (Current.Version <> Account.Version) then
      raise EAuthentication.Create('Invalid credentials.');
    Result.Identity.UserId := Current.Id;
    Result.Identity.DisplayName := Current.DisplayName;
    Result.Identity.Permissions := FAccounts.Permissions(Current.Id);
    FSessions.Insert(FPasswords.TokenHash(Result.Token), Current.Id,
      Result.ExpiresAt);
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
end;

end.
