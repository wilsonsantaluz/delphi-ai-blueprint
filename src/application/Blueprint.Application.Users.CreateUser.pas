unit Blueprint.Application.Users.CreateUser;

// Use case: create an administrator account. A password is mandatory.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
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
    FAudit: IObservabilityRepository;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const ARoles: IRoleRepository; const AUnitOfWork: IUnitOfWork;
      const AIds: IIdGenerator; const APolicy: IIdentityPolicy;
      const APasswords: IPasswordService;
      const AAudit: IObservabilityRepository);
    function Execute(const AInput: TCreateUserInput): TAccountDto;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Errors,
  Blueprint.Application.Users.Validation;

constructor TCreateUser.Create(const AAccounts: IAccountRepository;
  const ARoles: IRoleRepository; const AUnitOfWork: IUnitOfWork;
  const AIds: IIdGenerator; const APolicy: IIdentityPolicy;
  const APasswords: IPasswordService;
  const AAudit: IObservabilityRepository);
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

function TCreateUser.Execute(const AInput: TCreateUserInput): TAccountDto;
var
  Hash: string;
  Account: TAccountDto;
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
      FAudit.Audit('users.saved', 'users', Account.Id);
    end);
  Result := Account;
end;

end.
