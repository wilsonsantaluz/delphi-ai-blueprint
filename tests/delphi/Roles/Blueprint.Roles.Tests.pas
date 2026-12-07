unit Blueprint.Roles.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Blueprint.Domain.Roles.Role,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Roles.Types,
  Blueprint.Application.Roles.CreateRole,
  Blueprint.Application.Roles.DeleteRole,
  Blueprint.Domain.Core.Errors,
  Blueprint.Tests.Fakes;

type
  [TestFixture]
  TRolesTests = class
  private
    FWorld: TFakeWorld;
    FRoles: TRolesFake;
    FWork: TWorkFake;
    FObservability: TObservabilityFake;
    FPolicy: IIdentityPolicy;
    FCreateRole: TCreateRole;
    FDeleteRole: TDeleteRole;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure BuiltInAdministratorRoleIsProtected;
  end;

implementation

function CreateRoleInput(const ACode, ADisplayName: string;
  const APermissions: TArray<string>): TCreateRoleInput;
begin
  Result.Code := ACode;
  Result.DisplayName := ADisplayName;
  Result.Permissions := APermissions;
end;

function DeleteRoleInput(const AId: string; const AVersion: Integer): TDeleteRoleInput;
begin
  Result.Id := AId;
  Result.ExpectedVersion := AVersion;
end;

procedure TRolesTests.Setup;
begin
  FWorld := TFakeWorld.Create;
  FRoles := FWorld.Roles;
  FWork := FWorld.Work;
  FObservability := FWorld.Observability;
  FPolicy := AdminPolicy;
  FCreateRole := TCreateRole.Create(FRoles, FWork, FWork, FPolicy, FObservability);
  FDeleteRole := TDeleteRole.Create(FRoles, FWork, FPolicy, FObservability);
end;

procedure TRolesTests.TearDown;
begin
  FDeleteRole.Free;
  FCreateRole.Free;
  FPolicy := nil;
  FWorld.Free;
end;

procedure TRolesTests.BuiltInAdministratorRoleIsProtected;
var Role: TRole;
begin
  Assert.WillRaise(procedure begin
    FCreateRole.Execute(CreateRoleInput('administrator', 'Administrator',
      ['customers.read'])) end, EDomainValidation);
  Role.Id := RoleId; Role.Code := 'administrator'; Role.DisplayName := 'Administrator';
  Role.Permissions := ['customers.read']; Role.Version := 1;
  FRoles.Insert(Role);
  Assert.WillRaise(procedure begin
    FDeleteRole.Execute(DeleteRoleInput(RoleId, 1)) end, EDomainValidation);
  Assert.AreEqual(1, FRoles.Items.Count);
end;

initialization
  TDUnitX.RegisterTestFixture(TRolesTests);
end.
