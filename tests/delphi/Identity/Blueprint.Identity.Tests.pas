unit Blueprint.Identity.Tests;

interface

uses
  System.SysUtils,
  System.DateUtils,
  DUnitX.TestFramework,
  Blueprint.Domain.Users.Account,
  Blueprint.Application.Identity.Types,
  Blueprint.Application.Identity.Login,
  Blueprint.Application.Identity.Authenticate,
  Blueprint.Application.Identity.Logout,
  Blueprint.Domain.Core.Errors,
  Blueprint.Tests.Fakes;

type
  [TestFixture]
  TIdentityTests = class
  private
    FWorld: TFakeWorld;
    FAccounts: TAccountsFake;
    FSessions: TSessionsFake;
    FWork: TWorkFake;
    FPasswords: TPasswordsFake;
    FLogin: TLogin;
    FAuthenticate: TAuthenticate;
    FLogout: TLogout;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure LoginRejectsUnknownUser;
    [Test] procedure LoginRejectsWrongPassword;
    [Test] procedure LoginRejectsInactiveUser;
    [Test] procedure LoginIssuesSessionWithPermissions;
    [Test] procedure SessionExpiryAndRevocationAreEnforced;
    [Test] procedure LogoutRevokesSession;
  end;

implementation

function LoginInput(const ALogin, APassword: string): TLoginInput;
begin
  Result.Login := ALogin;
  Result.Password := APassword;
end;

procedure TIdentityTests.Setup;
begin
  FWorld := TFakeWorld.Create;
  FAccounts := FWorld.Accounts;
  FSessions := FWorld.Sessions;
  FWork := FWorld.Work;
  FPasswords := FWorld.Passwords;
  FLogin := TLogin.Create(FAccounts, FSessions, FWork, FPasswords, 'hash:dummy');
  FAuthenticate := TAuthenticate.Create(FSessions, FWork, FPasswords);
  FLogout := TLogout.Create(FSessions, FWork, FPasswords);
end;

procedure TIdentityTests.TearDown;
begin
  FLogout.Free;
  FAuthenticate.Free;
  FLogin.Free;
  FWorld.Free;
end;

procedure TIdentityTests.LoginRejectsUnknownUser;
begin
  Assert.WillRaise(procedure begin FLogin.Execute(LoginInput('ghost', 'whatever')) end,
    EAuthentication);
  Assert.AreEqual(0, FSessions.Rows.Count);
end;

procedure TIdentityTests.LoginRejectsWrongPassword;
begin
  FWorld.Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Assert.WillRaise(procedure begin
    FLogin.Execute(LoginInput('ada', 'Wrong-Password-1')) end, EAuthentication);
  Assert.AreEqual(0, FSessions.Rows.Count);
end;

procedure TIdentityTests.LoginRejectsInactiveUser;
var Account: TAccount;
begin
  FWorld.Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Account := FAccounts.Items[0];
  Account.Active := False;
  FAccounts.Items[0] := Account;
  Assert.WillRaise(procedure begin
    FLogin.Execute(LoginInput('ada', 'Secret-Password-1')) end, EAuthentication);
end;

procedure TIdentityTests.LoginIssuesSessionWithPermissions;
var Session: TLoginResult;
begin
  FWorld.Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read', 'customers.write']);
  Session := FLogin.Execute(LoginInput('ada', 'Secret-Password-1'));
  Assert.AreEqual(64, Length(Session.Token));
  Assert.AreEqual(ActorId, Session.Identity.UserId);
  Assert.AreEqual(2, Length(Session.Identity.Permissions));
  Assert.AreEqual(1, FSessions.Rows.Count);
  Assert.IsTrue(Session.ExpiresAt > TTimeZone.Local.ToUniversalTime(Now));
end;

procedure TIdentityTests.SessionExpiryAndRevocationAreEnforced;
var Session: TLoginResult; Row: TSessionRow;
begin
  FWorld.Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Session := FLogin.Execute(LoginInput('ada', 'Secret-Password-1'));
  Assert.AreEqual(ActorId, FAuthenticate.Execute(Session.Token).UserId);
  Assert.WillRaise(procedure begin FAuthenticate.Execute('short') end, EAuthentication);
  Assert.WillRaise(procedure begin
    FAuthenticate.Execute(StringOfChar('b', 64)) end, EAuthentication);
  Row := FSessions.Rows[Session.Token];
  Row.ExpiresAt := TTimeZone.Local.ToUniversalTime(Now) - 1;
  Assert.WillRaise(procedure begin FAuthenticate.Execute(Session.Token) end, EAuthentication);
  Row.ExpiresAt := TTimeZone.Local.ToUniversalTime(Now) + 1;
  Row.Revoked := True;
  Assert.WillRaise(procedure begin FAuthenticate.Execute(Session.Token) end, EAuthentication);
end;

procedure TIdentityTests.LogoutRevokesSession;
var Session: TLoginResult;
begin
  FWorld.Grant(ActorId, 'ada', 'Secret-Password-1', 'operator', ['customers.read']);
  Session := FLogin.Execute(LoginInput('ada', 'Secret-Password-1'));
  FLogout.Execute(Session.Token);
  Assert.WillRaise(procedure begin FAuthenticate.Execute(Session.Token) end, EAuthentication);
end;

initialization
  TDUnitX.RegisterTestFixture(TIdentityTests);
end.
