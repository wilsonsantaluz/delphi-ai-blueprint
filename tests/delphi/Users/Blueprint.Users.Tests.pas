unit Blueprint.Users.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Users.Account,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Identity.Types,
  Blueprint.Application.Identity.Login,
  Blueprint.Application.Users.Types,
  Blueprint.Application.Users.CreateUser,
  Blueprint.Application.Users.UpdateUser,
  Blueprint.Application.Users.DeleteUser,
  Blueprint.Application.Users.ListUsers,
  Blueprint.Application.Dashboard.GetDashboard,
  Blueprint.Domain.Core.Errors,
  Blueprint.Tests.Fakes;

type
  [TestFixture]
  TUsersTests = class
  private
    FWorld: TFakeWorld;
    FAccounts: TAccountsFake;
    FRoles: TRolesFake;
    FSessions: TSessionsFake;
    FWork: TWorkFake;
    FPasswords: TPasswordsFake;
    FObservability: TObservabilityFake;
    FPolicy: IIdentityPolicy;
    FCreateUser: TCreateUser;
    FUpdateUser: TUpdateUser;
    FLogin: TLogin;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure EmptyIdentityIsUnauthenticated;
    [Test] procedure MissingPermissionIsDenied;
    [Test] procedure SaveUserRequiresPasswordForNewAccount;
    [Test] procedure SaveUserRefusesSelfEdit;
    [Test] procedure SaveUserUpdateVersionsAndRevokesSessions;
  end;

implementation

function LoginInput(const ALogin, APassword: string): TLoginInput;
begin
  Result.Login := ALogin;
  Result.Password := APassword;
end;

function CreateUserInput(const ALogin, ADisplayName, APassword: string):
  TCreateUserInput;
begin
  Result.Login := ALogin;
  Result.DisplayName := ADisplayName;
  Result.Active := True;
  Result.RoleIds := [];
  Result.Password := APassword;
end;

function UpdateUserInput(const AId, ALogin, ADisplayName: string;
  const ARoleIds: TArray<string>; const APassword: string;
  const AVersion: Integer): TUpdateUserInput;
begin
  Result.Id := AId;
  Result.Login := ALogin;
  Result.DisplayName := ADisplayName;
  Result.Active := True;
  Result.RoleIds := ARoleIds;
  Result.Password := APassword;
  Result.ExpectedVersion := AVersion;
end;

function DeleteUserInput(const AId: string; const AVersion: Integer): TDeleteUserInput;
begin
  Result.Id := AId;
  Result.ExpectedVersion := AVersion;
end;

procedure TUsersTests.Setup;
begin
  FWorld := TFakeWorld.Create;
  FAccounts := FWorld.Accounts;
  FRoles := FWorld.Roles;
  FSessions := FWorld.Sessions;
  FWork := FWorld.Work;
  FPasswords := FWorld.Passwords;
  FObservability := FWorld.Observability;
  FPolicy := AdminPolicy;
  FCreateUser := TCreateUser.Create(FAccounts, FRoles, FWork, FWork, FPolicy,
    FPasswords, FObservability);
  FUpdateUser := TUpdateUser.Create(FAccounts, FRoles, FSessions, FWork, FPolicy,
    FPasswords, FObservability);
  FLogin := TLogin.Create(FAccounts, FSessions, FWork, FPasswords, 'hash:dummy');
end;

procedure TUsersTests.TearDown;
begin
  FLogin.Free;
  FUpdateUser.Free;
  FCreateUser.Free;
  FPolicy := nil;
  FWorld.Free;
end;

procedure TUsersTests.EmptyIdentityIsUnauthenticated;
var Anonymous: TListUsers; Q: TPageQuery;
begin
  Anonymous := TListUsers.Create(FAccounts, FWork, Policy(AnonymousIdentity));
  try
    Q.Page := 1; Q.PageSize := 20;
    Assert.WillRaise(procedure begin Anonymous.Execute(Q) end, EAuthentication);
  finally Anonymous.Free end;
end;

procedure TUsersTests.MissingPermissionIsDenied;
var Limited: IIdentityPolicy; Users: TListUsers; Remove: TDeleteUser;
  Dashboard: TGetDashboard; Q: TPageQuery;
begin
  Limited := Policy(IdentityWith(['dashboard.read']));
  Users := TListUsers.Create(FAccounts, FWork, Limited);
  Remove := TDeleteUser.Create(FAccounts, FWork, Limited, FObservability);
  Dashboard := TGetDashboard.Create(FObservability, FWork, Limited);
  try
    Q.Page := 1; Q.PageSize := 20;
    Assert.WillRaise(procedure begin Users.Execute(Q) end, EPermissionDenied);
    Assert.WillRaise(procedure begin Remove.Execute(DeleteUserInput(OtherId, 1)) end,
      EPermissionDenied);
    Dashboard.Execute;
  finally
    Dashboard.Free; Remove.Free; Users.Free;
  end;
end;

procedure TUsersTests.SaveUserRequiresPasswordForNewAccount;
begin
  Assert.WillRaise(procedure begin
    FCreateUser.Execute(CreateUserInput('new', 'New', '')) end, EDomainValidation);
  Assert.AreEqual(0, FAccounts.Count);
end;

procedure TUsersTests.SaveUserRefusesSelfEdit;
begin
  Assert.WillRaise(procedure begin
    FUpdateUser.Execute(UpdateUserInput(ActorId, 'me', 'Me', [], 'Secret-Password-1', 1))
    end, EDomainValidation);
end;

procedure TUsersTests.SaveUserUpdateVersionsAndRevokesSessions;
var Saved: TAccount; Session: TLoginResult; Input: TUpdateUserInput;
begin
  FWorld.Grant(OtherId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Session := FLogin.Execute(LoginInput('ada', 'Secret-Password-1'));
  Input := UpdateUserInput(OtherId, 'ada', 'Ada Lovelace', [RoleId], '', 1);
  Saved := FUpdateUser.Execute(Input);
  Assert.AreEqual(2, Saved.Version);
  Assert.AreEqual('Ada Lovelace', FAccounts.Items[0].DisplayName);
  Assert.IsTrue(FSessions.Rows[Session.Token].Revoked);
  Assert.WillRaise(procedure begin FUpdateUser.Execute(Input) end, EVersionConflict);
end;

initialization
  TDUnitX.RegisterTestFixture(TUsersTests);
end.
