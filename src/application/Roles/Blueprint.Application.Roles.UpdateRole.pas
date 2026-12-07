unit Blueprint.Application.Roles.UpdateRole;

// Use case: update a role under optimistic concurrency. The built-in
// administrator role cannot be renamed or edited.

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
  TUpdateRole = class
  private
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IAuditWriter;
  public
    constructor Create(const ARoles: IRoleRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IAuditWriter);
    function Execute(const AInput: TUpdateRoleInput): TRole;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors,
  Blueprint.Application.Roles.Validation;

constructor TUpdateRole.Create(const ARoles: IRoleRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
  const AAudit: IAuditWriter);
begin
  inherited Create;
  if (ARoles = nil) or (AUnitOfWork = nil) or (APolicy = nil) or
     (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRoles := ARoles;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
  FAudit := AAudit;
end;

function TUpdateRole.Execute(const AInput: TUpdateRoleInput): TRole;
var
  Old: TRole;
  Role: TRole;
begin
  FPolicy.Require('roles.manage');
  if AInput.ExpectedVersion < 1 then
    raise EDomainValidation.Create('Expected version required.');
  Role := RoleOf(AInput);
  Role.Version := AInput.ExpectedVersion + 1;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      ValidateRole(Role);
      if Role.Code = 'administrator' then
        raise EDomainValidation.Create('The built-in administrator role is protected.');
      if not FRoles.Find(Role.Id, Old) then
        raise ENotFound.Create('Role not found.');
      if Old.Code = 'administrator' then
        raise EDomainValidation.Create('The built-in administrator role is protected.');
      if not FRoles.Update(Role, AInput.ExpectedVersion) then
        raise EVersionConflict.Create('Role was modified.');
      FAudit.Append('roles.saved', 'roles', Role.Id);
    end);
  Result := Role;
end;

end.
