unit Blueprint.Desktop.Ownership.Tests;

// Regression tests for audit defect O1: every screen created its controller in
// Bind/Configure and never freed it. Each test builds a screen from its DFM
// without a parent (nothing is shown, no message loop, no input), binds it,
// rebinds it and frees it; the per-test leak monitor fails the test if the
// controller - or anything else the screen allocated - outlives the screen.
// The leak monitor is the assertion: these tests make no explicit Assert.
//
// As in the shell, a frame is created before it has a parent; VCL then uses
// Application.Handle as its window parent while the DFM streams (some Rhema
// controls measure text during loading). The runner gives Application a
// hidden utility window, as a GUI process has; nothing is ever shown.
//
// The API connection points at a closed loopback port, so Bind's first request
// fails fast and the screen shows its error state; no server is needed.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TScreenOwnershipTests = class
  public
    // Creates and frees every screen once: DFM class lookups, theme tokens,
    // fonts and Winsock state are process-wide and must not count as leaks.
    [SetupFixture] procedure WarmUpScreens;
    [Test] procedure CustomersFrameFreesItsController;
    [Test] procedure UsersFrameFreesItsController;
    [Test] procedure RolesFrameFreesItsController;
    [Test] procedure AuditListFreesItsController;
    [Test] procedure LogsListFreesItsController;
    [Test] procedure DashboardViewFreesItsController;
    [Test] procedure SettingsViewFreesItsController;
    [Test] procedure LoginFormFreesItsController;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Http, Blueprint.Desktop.Core.Session,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Customers.Frame, Blueprint.Desktop.Users.Frame,
  Blueprint.Desktop.Roles.Frame, Blueprint.Desktop.Audit.List,
  Blueprint.Desktop.Logs.List, Blueprint.Desktop.Dashboard.View,
  Blueprint.Desktop.Settings.View, Blueprint.Desktop.Shell.Login;

const
  // Port 9 (discard) is not served on the test host: connections are refused.
  ClosedApi = 'http://127.0.0.1:9';

function AdminSession: TSessionInfo;
begin
  Result.Token := StringOfChar('a', 64);
  Result.UserId := '123e4567-e89b-42d3-a456-426614174000';
  Result.DisplayName := 'Test';
  Result.ExpiresAt := '';
  Result.Permissions := ['customers.read', 'customers.write', 'customers.delete',
    'users.manage', 'roles.manage', 'audit.read', 'logs.read', 'dashboard.read'];
end;

procedure BindTwiceAndFree(const AFrameClass: TBlueprintFrameClass);
var
  Connection: TApiConnection;
  Context: TScreenContext;
  Frame: TBlueprintFrame;
begin
  Connection := TApiConnection.Create(ClosedApi);
  try
    Context.Connection := Connection;
    Context.Session := AdminSession;
    Context.OnThemeChanged := nil;
    Frame := AFrameClass.Create(nil);
    try
      // Failures from the unreachable API are expected; ownership is what
      // is under test. Binding twice must not orphan the first controller.
      try Frame.Bind(Context) except on Exception do ; end;
      try Frame.Bind(Context) except on Exception do ; end;
    finally
      Frame.Free;
    end;
  finally
    Connection.Free;
  end;
end;

procedure ConfigureTwiceAndFreeLogin;
var
  Connection: TApiConnection;
  Form: TLoginForm;
begin
  Connection := TApiConnection.Create(ClosedApi);
  try
    Form := TLoginForm.Create(nil);
    try
      Form.Configure(Connection);
      Form.Configure(Connection);
    finally
      Form.Free;
    end;
  finally
    Connection.Free;
  end;
end;

procedure TScreenOwnershipTests.WarmUpScreens;
begin
  BindTwiceAndFree(TCustomersFrame);
  BindTwiceAndFree(TUsersFrame);
  BindTwiceAndFree(TRolesFrame);
  BindTwiceAndFree(TAuditList);
  BindTwiceAndFree(TLogsList);
  BindTwiceAndFree(TDashboardView);
  BindTwiceAndFree(TSettingsView);
  ConfigureTwiceAndFreeLogin;
end;

procedure TScreenOwnershipTests.CustomersFrameFreesItsController;
begin
  BindTwiceAndFree(TCustomersFrame);
end;

procedure TScreenOwnershipTests.UsersFrameFreesItsController;
begin
  BindTwiceAndFree(TUsersFrame);
end;

procedure TScreenOwnershipTests.RolesFrameFreesItsController;
begin
  BindTwiceAndFree(TRolesFrame);
end;

procedure TScreenOwnershipTests.AuditListFreesItsController;
begin
  BindTwiceAndFree(TAuditList);
end;

procedure TScreenOwnershipTests.LogsListFreesItsController;
begin
  BindTwiceAndFree(TLogsList);
end;

procedure TScreenOwnershipTests.DashboardViewFreesItsController;
begin
  BindTwiceAndFree(TDashboardView);
end;

procedure TScreenOwnershipTests.SettingsViewFreesItsController;
begin
  BindTwiceAndFree(TSettingsView);
end;

procedure TScreenOwnershipTests.LoginFormFreesItsController;
begin
  ConfigureTwiceAndFreeLogin;
end;

initialization
  TDUnitX.RegisterTestFixture(TScreenOwnershipTests);

end.
