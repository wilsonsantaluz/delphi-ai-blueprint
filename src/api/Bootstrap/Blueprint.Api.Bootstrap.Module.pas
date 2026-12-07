unit Blueprint.Api.Bootstrap.Module;

// Composition of the local `--bootstrap` command (registration point: may
// name infrastructure). There is no signed-in user yet, so the persistence
// actor is a fixed non-user UUID that keeps audit rows queryable.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Bootstrap.BootstrapAdministrator;

type
  TBootstrapModule = class sealed
  public
    // Sets the bootstrap actor on the request's persistence; the caller frees
    // the returned use case.
    class function BootstrapAdministrator(const ARequest: TApiRequestContext): TBootstrapAdministrator; static;
  end;

implementation

uses
  Blueprint.Domain.Users.Repository,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Identity.Passwords,
  Blueprint.Infrastructure.Roles.Repository,
  Blueprint.Infrastructure.Users.Repository;

const
  BootstrapActorId = '00000000-0000-0000-0000-000000000000';

class function TBootstrapModule.BootstrapAdministrator(
  const ARequest: TApiRequestContext): TBootstrapAdministrator;
var
  Data: TRequestPersistence;
  Accounts: IAccountRepository;
  Roles: IRoleRepository;
  Passwords: IPasswordService;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Data.SetActor(BootstrapActorId);
  Accounts := TAccountRepository.Create(Data);
  Roles := TRoleRepository.Create(Data);
  Passwords := TWindowsPasswordService.Create;
  Result := TBootstrapAdministrator.Create(Accounts, Roles, Data, Data,
    Passwords, Data);
end;

end.
