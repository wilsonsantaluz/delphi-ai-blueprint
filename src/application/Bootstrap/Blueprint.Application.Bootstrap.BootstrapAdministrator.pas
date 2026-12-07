unit Blueprint.Application.Bootstrap.BootstrapAdministrator;

// Use case: create the first administrator and the built-in administrator
// role. Invoked by a local CLI command only, never through an HTTP route.

interface

uses
  Blueprint.Domain.Core.Audit,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Domain.Identity.Permissions,
  Blueprint.Application.Core.Transactions;

type
  TBootstrapAdministrator = class
  private
    FAccounts: IAccountRepository;
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FIds: IIdGenerator;
    FPasswords: IPasswordService;
    FAudit: IAuditWriter;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const ARoles: IRoleRepository; const AUnitOfWork: IUnitOfWork;
      const AIds: IIdGenerator; const APasswords: IPasswordService;
      const AAudit: IAuditWriter);
    procedure Execute(const ALogin, APassword: string);
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors,
  Blueprint.Application.Users.Validation;

constructor TBootstrapAdministrator.Create(const AAccounts: IAccountRepository;
  const ARoles: IRoleRepository; const AUnitOfWork: IUnitOfWork;
  const AIds: IIdGenerator; const APasswords: IPasswordService;
  const AAudit: IAuditWriter);
begin
  inherited Create;
  if (AAccounts = nil) or (ARoles = nil) or (AUnitOfWork = nil) or
     (AIds = nil) or (APasswords = nil) or (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FAccounts := AAccounts;
  FRoles := ARoles;
  FUnitOfWork := AUnitOfWork;
  FIds := AIds;
  FPasswords := APasswords;
  FAudit := AAudit;
end;

procedure TBootstrapAdministrator.Execute(const ALogin, APassword: string);
var
  User: TAccount;
  Role: TRole;
  Hash: string;
begin
  Hash := FPasswords.Hash(APassword);
  User.Id := FIds.NewId;
  User.Login := Trim(ALogin);
  User.DisplayName := 'Administrator';
  User.Active := True;
  User.Version := 1;
  Role.Id := FIds.NewId;
  Role.Code := 'administrator';
  Role.DisplayName := 'Administrator';
  Role.Version := 1;
  Role.Permissions := PermissionCatalog;
  User.RoleIds := [Role.Id];
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      if FAccounts.Count <> 0 then
        raise EDomainValidation.Create('Bootstrap requires an empty users table.');
      FRoles.Insert(Role);
      ValidateAccount(FRoles, User);
      FAccounts.Insert(User, Hash);
      FAudit.Append('users.bootstrapped', 'users', User.Id);
    end);
end;

end.
