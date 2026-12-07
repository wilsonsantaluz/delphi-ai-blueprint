unit Blueprint.Application.Roles.CreateRole;

// Use case: create a role. The built-in administrator code is protected.

interface

uses
  Blueprint.Domain.Core.Audit,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions,
  Blueprint.Application.Roles.Types;

type
  TCreateRole = class
  private
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FIds: IIdGenerator;
    FPolicy: IIdentityPolicy;
    FAudit: IAuditWriter;
  public
    constructor Create(const ARoles: IRoleRepository;
      const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
      const APolicy: IIdentityPolicy;
      const AAudit: IAuditWriter);
    function Execute(const AInput: TCreateRoleInput): TRole;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors,
  Blueprint.Application.Roles.Validation;

constructor TCreateRole.Create(const ARoles: IRoleRepository;
  const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
  const APolicy: IIdentityPolicy; const AAudit: IAuditWriter);
begin
  inherited Create;
  if (ARoles = nil) or (AUnitOfWork = nil) or (AIds = nil) or
     (APolicy = nil) or (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRoles := ARoles;
  FUnitOfWork := AUnitOfWork;
  FIds := AIds;
  FPolicy := APolicy;
  FAudit := AAudit;
end;

function TCreateRole.Execute(const AInput: TCreateRoleInput): TRole;
var
  Role: TRole;
begin
  FPolicy.Require('roles.manage');
  Role := RoleOf(AInput);
  Role.Id := FIds.NewId;
  Role.Version := 1;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      ValidateRole(Role);
      if Role.Code = 'administrator' then
        raise EDomainValidation.Create('The built-in administrator role is protected.');
      FRoles.Insert(Role);
      FAudit.Append('roles.saved', 'roles', Role.Id);
    end);
  Result := Role;
end;

end.
