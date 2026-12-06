unit Blueprint.Application.Users.DeleteUser;

// Use case: delete an administrator account under optimistic concurrency.
// Deleting the caller's own account is refused.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.Users.Types;

type
  TDeleteUser = class
  private
    FAccounts: IAccountRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IObservabilityRepository;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IObservabilityRepository);
    procedure Execute(const AInput: TDeleteUserInput);
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Errors;

constructor TDeleteUser.Create(const AAccounts: IAccountRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
  const AAudit: IObservabilityRepository);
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
  Old: TAccountDto;
begin
  FPolicy.Require('users.manage');
  if AInput.Id = FPolicy.UserId then
    raise EDomainValidation.Create('Cannot delete your current account.');
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      if not FAccounts.Find(AInput.Id, Old) then
        raise EResourceNotFound.Create('User not found.');
      if not FAccounts.Delete(AInput.Id, AInput.ExpectedVersion) then
        raise EResourceVersion.Create('User was modified.');
      FAudit.Audit('users.deleted', 'users', AInput.Id);
    end);
end;

end.
