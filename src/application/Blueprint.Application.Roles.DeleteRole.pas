unit Blueprint.Application.Roles.DeleteRole;

// Use case: delete a role under optimistic concurrency. The built-in
// administrator role is protected.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.Roles.Types;

type
  TDeleteRole = class
  private
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IObservabilityRepository;
  public
    constructor Create(const ARoles: IRoleRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IObservabilityRepository);
    procedure Execute(const AInput: TDeleteRoleInput);
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Errors;

constructor TDeleteRole.Create(const ARoles: IRoleRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
  const AAudit: IObservabilityRepository);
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
  Old: TRoleDto;
begin
  FPolicy.Require('roles.manage');
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      if not FRoles.Find(AInput.Id, Old) then
        raise EResourceNotFound.Create('Role not found.');
      if Old.Code = 'administrator' then
        raise EDomainValidation.Create('The built-in administrator role is protected.');
      if not FRoles.Delete(AInput.Id, AInput.ExpectedVersion) then
        raise EResourceVersion.Create('Role was modified.');
      FAudit.Audit('roles.deleted', 'roles', AInput.Id);
    end);
end;

end.
