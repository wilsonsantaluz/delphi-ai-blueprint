unit Blueprint.Application.Roles.UpdateRole;

// Use case: update a role under optimistic concurrency. The built-in
// administrator role cannot be renamed or edited.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.Roles.Types;

type
  TUpdateRole = class
  private
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IObservabilityRepository;
  public
    constructor Create(const ARoles: IRoleRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IObservabilityRepository);
    function Execute(const AInput: TUpdateRoleInput): TRoleDto;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Errors,
  Blueprint.Application.Roles.Validation;

constructor TUpdateRole.Create(const ARoles: IRoleRepository;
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

function TUpdateRole.Execute(const AInput: TUpdateRoleInput): TRoleDto;
var
  Old: TRoleDto;
  Role: TRoleDto;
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
        raise EResourceNotFound.Create('Role not found.');
      if Old.Code = 'administrator' then
        raise EDomainValidation.Create('The built-in administrator role is protected.');
      if not FRoles.Update(Role, AInput.ExpectedVersion) then
        raise EResourceVersion.Create('Role was modified.');
      FAudit.Audit('roles.saved', 'roles', Role.Id);
    end);
  Result := Role;
end;

end.
