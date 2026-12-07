unit Blueprint.Application.Users.CreateUser;

// Use case: create an administrator account. A password is mandatory.

interface

uses
  Blueprint.Domain.Core.Audit,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions,
  Blueprint.Application.Users.Types;

type
  TCreateUser = class
  private
    FAccounts: IAccountRepository;
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FIds: IIdGenerator;
    FPolicy: IIdentityPolicy;
    FPasswords: IPasswordService;
    FAudit: IAuditWriter;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const ARoles: IRoleRepository; const AUnitOfWork: IUnitOfWork;
      const AIds: IIdGenerator; const APolicy: IIdentityPolicy;
      const APasswords: IPasswordService;
      const AAudit: IAuditWriter);
    function Execute(const AInput: TCreateUserInput): TAccount;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors,
  Blueprint.Application.Users.Validation;

constructor TCreateUser.Create(const AAccounts: IAccountRepository;
  const ARoles: IRoleRepository; const AUnitOfWork: IUnitOfWork;
  const AIds: IIdGenerator; const APolicy: IIdentityPolicy;
  const APasswords: IPasswordService;
  const AAudit: IAuditWriter);
begin
  inherited Create;
  if (AAccounts = nil) or (ARoles = nil) or (AUnitOfWork = nil) or
     (AIds = nil) or (APolicy = nil) or (APasswords = nil) or (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FAccounts := AAccounts;
  FRoles := ARoles;
  FUnitOfWork := AUnitOfWork;
  FIds := AIds;
  FPolicy := APolicy;
  FPasswords := APasswords;
  FAudit := AAudit;
end;

function TCreateUser.Execute(const AInput: TCreateUserInput): TAccount;
var
  Hash: string;
  Account: TAccount;
begin
  FPolicy.Require('users.manage');
  Hash := '';
  if AInput.Password <> '' then
    Hash := FPasswords.Hash(AInput.Password);
  Account := AccountOf(AInput);
  Account.Id := FIds.NewId;
  Account.Version := 1;
  if Hash = '' then
    raise EDomainValidation.Create('Password required for a new user.');
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      ValidateAccount(FRoles, Account);
      FAccounts.Insert(Account, Hash);
      FAudit.Append('users.saved', 'users', Account.Id);
    end);
  Result := Account;
end;

end.
