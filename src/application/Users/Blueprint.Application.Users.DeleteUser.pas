unit Blueprint.Application.Users.DeleteUser;

// Use case: delete an administrator account under optimistic concurrency.
// Deleting the caller's own account is refused.

interface

uses
  Blueprint.Domain.Core.Audit,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions,
  Blueprint.Application.Users.Types,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Users.Repository;

type
  TDeleteUser = class
  private
    FAccounts: IAccountRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IAuditWriter;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IAuditWriter);
    procedure Execute(const AInput: TDeleteUserInput);
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors,
  Blueprint.Domain.Users.Account;

constructor TDeleteUser.Create(const AAccounts: IAccountRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
  const AAudit: IAuditWriter);
begin
  inherited Create;
  if (AAccounts = nil) or (AUnitOfWork = nil) or (APolicy = nil) or
     (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FAccounts := AAccounts;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
  FAudit := AAudit;
end;

procedure TDeleteUser.Execute(const AInput: TDeleteUserInput);
var
  Old: TAccount;
begin
  FPolicy.Require('users.manage');
  if AInput.Id = FPolicy.UserId then
    raise EDomainValidation.Create('Cannot delete your current account.');
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      if not FAccounts.Find(AInput.Id, Old) then
        raise ENotFound.Create('User not found.');
      if not FAccounts.Delete(AInput.Id, AInput.ExpectedVersion) then
        raise EVersionConflict.Create('User was modified.');
      FAudit.Append('users.deleted', 'users', AInput.Id);
    end);
end;

end.
