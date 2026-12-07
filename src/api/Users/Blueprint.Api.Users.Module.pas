unit Blueprint.Api.Users.Module;

// Composition of the Users use cases from the request context (registration
// point: may name infrastructure). Each factory returns a new use case owned
// by the caller, which frees it after Execute. Repositories are reference
// counted; the use case keeps the only lasting reference.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Users.CreateUser,
  Blueprint.Application.Users.UpdateUser,
  Blueprint.Application.Users.DeleteUser,
  Blueprint.Application.Users.ListUsers;

type
  TUsersModule = class sealed
  public
    class function CreateUser(const ARequest: TApiRequestContext): TCreateUser; static;
    class function UpdateUser(const ARequest: TApiRequestContext): TUpdateUser; static;
    class function DeleteUser(const ARequest: TApiRequestContext): TDeleteUser; static;
    class function ListUsers(const ARequest: TApiRequestContext): TListUsers; static;
  end;

implementation

uses
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Identity.Passwords,
  Blueprint.Infrastructure.Identity.Repository,
  Blueprint.Infrastructure.Roles.Repository,
  Blueprint.Infrastructure.Users.Repository;

class function TUsersModule.CreateUser(
  const ARequest: TApiRequestContext): TCreateUser;
var
  Data: TRequestPersistence;
  Accounts: IAccountRepository;
  Roles: IRoleRepository;
  Passwords: IPasswordService;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Accounts := TAccountRepository.Create(Data);
  Roles := TRoleRepository.Create(Data);
  Passwords := TWindowsPasswordService.Create;
  Result := TCreateUser.Create(Accounts, Roles, Data, Data, ARequest.Policy,
    Passwords, Data);
end;

class function TUsersModule.UpdateUser(
  const ARequest: TApiRequestContext): TUpdateUser;
var
  Data: TRequestPersistence;
  Accounts: IAccountRepository;
  Roles: IRoleRepository;
  Sessions: ISessionRepository;
  Passwords: IPasswordService;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Accounts := TAccountRepository.Create(Data);
  Roles := TRoleRepository.Create(Data);
  Sessions := TSessionRepository.Create(Data);
  Passwords := TWindowsPasswordService.Create;
  Result := TUpdateUser.Create(Accounts, Roles, Sessions, Data,
    ARequest.Policy, Passwords, Data);
end;

class function TUsersModule.DeleteUser(
  const ARequest: TApiRequestContext): TDeleteUser;
var
  Data: TRequestPersistence;
  Accounts: IAccountRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Accounts := TAccountRepository.Create(Data);
  Result := TDeleteUser.Create(Accounts, Data, ARequest.Policy, Data);
end;

class function TUsersModule.ListUsers(
  const ARequest: TApiRequestContext): TListUsers;
var
  Data: TRequestPersistence;
  Accounts: IAccountRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Accounts := TAccountRepository.Create(Data);
  Result := TListUsers.Create(Accounts, Data, ARequest.Policy);
end;

end.
