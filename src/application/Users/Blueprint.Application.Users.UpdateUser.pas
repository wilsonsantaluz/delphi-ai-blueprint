unit Blueprint.Application.Users.UpdateUser;

// Use case: update an administrator account under optimistic concurrency.
// Editing the caller's own account is refused; sessions are revoked.

interface

uses
  Blueprint.Domain.Core.Audit,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions,
  Blueprint.Application.Users.Types,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions;

type
  TUpdateUser = class
  private
    FAccounts: IAccountRepository;
    FRoles: IRoleRepository;
    FSessions: ISessionRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FPasswords: IPasswordService;
    FAudit: IAuditWriter;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const ARoles: IRoleRepository; const ASessions: ISessionRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const APasswords: IPasswordService;
      const AAudit: IAuditWriter);
    function Execute(const AInput: TUpdateUserInput): TAccount;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors,
  Blueprint.Application.Users.Validation;

constructor TUpdateUser.Create(const AAccounts: IAccountRepository;
  const ARoles: IRoleRepository; const ASessions: ISessionRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
  const APasswords: IPasswordService;
  const AAudit: IAuditWriter);
begin
  inherited Create;
  if (AAccounts = nil) or (ARoles = nil) or (ASessions = nil) or
     (AUnitOfWork = nil) or (APolicy = nil) or (APasswords = nil) or
     (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FAccounts := AAccounts;
  FRoles := ARoles;
  FSessions := ASessions;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
  FPasswords := APasswords;
  FAudit := AAudit;
end;

function TUpdateUser.Execute(const AInput: TUpdateUserInput): TAccount;
var
  Hash: string;
  Old: TAccount;
  Account: TAccount;
begin
  FPolicy.Require('users.manage');
  if AInput.ExpectedVersion < 1 then
    raise EDomainValidation.Create('Expected version required.');
  if AInput.Id = FPolicy.UserId then
    raise EDomainValidation.Create('Use another administrator to change your account.');
  Hash := '';
  if AInput.Password <> '' then
    Hash := FPasswords.Hash(AInput.Password);
  Account := AccountOf(AInput);
  Account.Version := AInput.ExpectedVersion + 1;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      ValidateAccount(FRoles, Account);
      if not FAccounts.Find(Account.Id, Old) then
        raise ENotFound.Create('User not found.');
      if not FAccounts.Update(Account, Hash, AInput.ExpectedVersion) then
        raise EVersionConflict.Create('User was modified.');
      FSessions.RevokeUser(Account.Id);
      FAudit.Append('users.saved', 'users', Account.Id);
    end);
  Result := Account;
end;

end.
