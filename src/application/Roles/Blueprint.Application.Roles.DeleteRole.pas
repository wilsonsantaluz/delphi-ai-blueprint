unit Blueprint.Application.Roles.DeleteRole;

// Use case: delete a role under optimistic concurrency. The built-in
// administrator role is protected.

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
  TDeleteRole = class
  private
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IAuditWriter;
  public
    constructor Create(const ARoles: IRoleRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IAuditWriter);
    procedure Execute(const AInput: TDeleteRoleInput);
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors;

constructor TDeleteRole.Create(const ARoles: IRoleRepository;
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

procedure TDeleteRole.Execute(const AInput: TDeleteRoleInput);
var
  Old: TRole;
begin
  FPolicy.Require('roles.manage');
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      if not FRoles.Find(AInput.Id, Old) then
        raise ENotFound.Create('Role not found.');
      if Old.Code = 'administrator' then
        raise EDomainValidation.Create('The built-in administrator role is protected.');
      if not FRoles.Delete(AInput.Id, AInput.ExpectedVersion) then
        raise EVersionConflict.Create('Role was modified.');
      FAudit.Append('roles.deleted', 'roles', AInput.Id);
    end);
end;

end.
