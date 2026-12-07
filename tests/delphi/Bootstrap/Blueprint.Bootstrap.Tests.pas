unit Blueprint.Bootstrap.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Blueprint.Application.Bootstrap.BootstrapAdministrator,
  Blueprint.Domain.Identity.Permissions,
  Blueprint.Domain.Core.Errors,
  Blueprint.Tests.Fakes;

type
  [TestFixture]
  TBootstrapTests = class
  private
    FWorld: TFakeWorld;
    FAccounts: TAccountsFake;
    FRoles: TRolesFake;
    FWork: TWorkFake;
    FPasswords: TPasswordsFake;
    FObservability: TObservabilityFake;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure BootstrapCreatesAdministratorAndRole;
    [Test] procedure BootstrapRefusesWhenUsersExist;
  end;

implementation

procedure TBootstrapTests.Setup;
begin
  FWorld := TFakeWorld.Create;
  FAccounts := FWorld.Accounts;
  FRoles := FWorld.Roles;
  FWork := FWorld.Work;
  FPasswords := FWorld.Passwords;
  FObservability := FWorld.Observability;
end;

procedure TBootstrapTests.TearDown;
begin
  FWorld.Free;
end;

procedure TBootstrapTests.BootstrapCreatesAdministratorAndRole;
var Bootstrap: TBootstrapAdministrator;
begin
  Bootstrap := TBootstrapAdministrator.Create(FAccounts, FRoles, FWork, FWork,
    FPasswords, FObservability);
  try
    Bootstrap.Execute('root', 'Secret-Password-1');
  finally Bootstrap.Free end;
  Assert.AreEqual(1, FAccounts.Count);
  Assert.AreEqual(1, FRoles.Items.Count);
  Assert.AreEqual('administrator', FRoles.Items[0].Code);
  Assert.AreEqual(Length(PermissionCatalog), Length(FRoles.Items[0].Permissions));
  Assert.IsTrue(FObservability.Events.Contains('users.bootstrapped'));
end;

procedure TBootstrapTests.BootstrapRefusesWhenUsersExist;
var Bootstrap: TBootstrapAdministrator;
begin
  FWorld.Grant(ActorId, 'root', 'Secret-Password-1', 'operator', ['customers.read']);
  Bootstrap := TBootstrapAdministrator.Create(FAccounts, FRoles, FWork, FWork,
    FPasswords, FObservability);
  try
    Assert.WillRaise(procedure begin Bootstrap.Execute('other', 'Secret-Password-1') end,
      EDomainValidation);
  finally Bootstrap.Free end;
  Assert.AreEqual(1, FAccounts.Count);
end;

initialization
  TDUnitX.RegisterTestFixture(TBootstrapTests);
end.
