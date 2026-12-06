unit Blueprint.Application.Roles.CreateRole;

// Use case: create a role. The built-in administrator code is protected.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.Roles.Types;

type
  TCreateRole = class
  private
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FIds: IIdGenerator;
    FPolicy: IIdentityPolicy;
    FAudit: IObservabilityRepository;
  public
    constructor Create(const ARoles: IRoleRepository;
      const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
      const APolicy: IIdentityPolicy;
      const AAudit: IObservabilityRepository);
    function Execute(const AInput: TCreateRoleInput): TRoleDto;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Errors,
  Blueprint.Application.Roles.Validation;

constructor TCreateRole.Create(const ARoles: IRoleRepository;
  const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
  const APolicy: IIdentityPolicy; const AAudit: IObservabilityRepository);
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

function TCreateRole.Execute(const AInput: TCreateRoleInput): TRoleDto;
var
  Role: TRoleDto;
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
      FAudit.Audit('roles.saved', 'roles', Role.Id);
    end);
  Result := Role;
end;

end.
