unit Blueprint.Api.Roles.Module;

// Composition of the Roles use cases from the request context (registration
// point: may name infrastructure). Each factory returns a new use case owned
// by the caller, which frees it after Execute.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Roles.CreateRole,
  Blueprint.Application.Roles.UpdateRole,
  Blueprint.Application.Roles.DeleteRole,
  Blueprint.Application.Roles.ListRoles;

type
  TRolesModule = class sealed
  public
    class function CreateRole(const ARequest: TApiRequestContext): TCreateRole; static;
    class function UpdateRole(const ARequest: TApiRequestContext): TUpdateRole; static;
    class function DeleteRole(const ARequest: TApiRequestContext): TDeleteRole; static;
    class function ListRoles(const ARequest: TApiRequestContext): TListRoles; static;
  end;

implementation

uses
  Blueprint.Domain.Roles.Repository,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Roles.Repository;

class function TRolesModule.CreateRole(
  const ARequest: TApiRequestContext): TCreateRole;
var
  Data: TRequestPersistence;
  Roles: IRoleRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Roles := TRoleRepository.Create(Data);
  Result := TCreateRole.Create(Roles, Data, Data, ARequest.Policy, Data);
end;

class function TRolesModule.UpdateRole(
  const ARequest: TApiRequestContext): TUpdateRole;
var
  Data: TRequestPersistence;
  Roles: IRoleRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Roles := TRoleRepository.Create(Data);
  Result := TUpdateRole.Create(Roles, Data, ARequest.Policy, Data);
end;

class function TRolesModule.DeleteRole(
  const ARequest: TApiRequestContext): TDeleteRole;
var
  Data: TRequestPersistence;
  Roles: IRoleRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Roles := TRoleRepository.Create(Data);
  Result := TDeleteRole.Create(Roles, Data, ARequest.Policy, Data);
end;

class function TRolesModule.ListRoles(
  const ARequest: TApiRequestContext): TListRoles;
var
  Data: TRequestPersistence;
  Roles: IRoleRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Roles := TRoleRepository.Create(Data);
  Result := TListRoles.Create(Roles, Data, ARequest.Policy);
end;

end.
