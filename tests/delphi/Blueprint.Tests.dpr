program Blueprint.Tests;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  Blueprint.Domain.Errors in '..\..\src\domain\Blueprint.Domain.Errors.pas',
  Blueprint.Domain.Entities.Customer in '..\..\src\domain\Blueprint.Domain.Entities.Customer.pas',
  Blueprint.Domain.Ports in '..\..\src\domain\Blueprint.Domain.Ports.pas',
  Blueprint.Domain.Security in '..\..\src\domain\Blueprint.Domain.Security.pas',
  Blueprint.Domain.Audit in '..\..\src\domain\Blueprint.Domain.Audit.pas',
  Blueprint.Domain.Management in '..\..\src\domain\Blueprint.Domain.Management.pas',
  Blueprint.Application.Authorization in '..\..\src\application\Blueprint.Application.Authorization.pas',
  Blueprint.Application.Transactions in '..\..\src\application\Blueprint.Application.Transactions.pas',
  Blueprint.Application.Customers.Types in '..\..\src\application\Blueprint.Application.Customers.Types.pas',
  Blueprint.Application.Customers.CreateCustomer in '..\..\src\application\Blueprint.Application.Customers.CreateCustomer.pas',
  Blueprint.Application.Customers.UpdateCustomer in '..\..\src\application\Blueprint.Application.Customers.UpdateCustomer.pas',
  Blueprint.Application.Customers.DeleteCustomer in '..\..\src\application\Blueprint.Application.Customers.DeleteCustomer.pas',
  Blueprint.Application.Authentication.Types in '..\..\src\application\Blueprint.Application.Authentication.Types.pas',
  Blueprint.Application.Authentication.Login in '..\..\src\application\Blueprint.Application.Authentication.Login.pas',
  Blueprint.Application.Authentication.Authenticate in '..\..\src\application\Blueprint.Application.Authentication.Authenticate.pas',
  Blueprint.Application.Authentication.Logout in '..\..\src\application\Blueprint.Application.Authentication.Logout.pas',
  Blueprint.Application.Bootstrap.BootstrapAdministrator in '..\..\src\application\Blueprint.Application.Bootstrap.BootstrapAdministrator.pas',
  Blueprint.Application.Users.Types in '..\..\src\application\Blueprint.Application.Users.Types.pas',
  Blueprint.Application.Users.Validation in '..\..\src\application\Blueprint.Application.Users.Validation.pas',
  Blueprint.Application.Users.CreateUser in '..\..\src\application\Blueprint.Application.Users.CreateUser.pas',
  Blueprint.Application.Users.UpdateUser in '..\..\src\application\Blueprint.Application.Users.UpdateUser.pas',
  Blueprint.Application.Users.DeleteUser in '..\..\src\application\Blueprint.Application.Users.DeleteUser.pas',
  Blueprint.Application.Users.ListUsers in '..\..\src\application\Blueprint.Application.Users.ListUsers.pas',
  Blueprint.Application.Roles.Types in '..\..\src\application\Blueprint.Application.Roles.Types.pas',
  Blueprint.Application.Roles.Validation in '..\..\src\application\Blueprint.Application.Roles.Validation.pas',
  Blueprint.Application.Roles.CreateRole in '..\..\src\application\Blueprint.Application.Roles.CreateRole.pas',
  Blueprint.Application.Roles.UpdateRole in '..\..\src\application\Blueprint.Application.Roles.UpdateRole.pas',
  Blueprint.Application.Roles.DeleteRole in '..\..\src\application\Blueprint.Application.Roles.DeleteRole.pas',
  Blueprint.Application.Roles.ListRoles in '..\..\src\application\Blueprint.Application.Roles.ListRoles.pas',
  Blueprint.Application.Preferences.Types in '..\..\src\application\Blueprint.Application.Preferences.Types.pas',
  Blueprint.Application.Preferences.GetPreferences in '..\..\src\application\Blueprint.Application.Preferences.GetPreferences.pas',
  Blueprint.Application.Preferences.SavePreferences in '..\..\src\application\Blueprint.Application.Preferences.SavePreferences.pas',
  Blueprint.Application.Observability.Types in '..\..\src\application\Blueprint.Application.Observability.Types.pas',
  Blueprint.Application.Dashboard.GetDashboard in '..\..\src\application\Blueprint.Application.Dashboard.GetDashboard.pas',
  Blueprint.Application.Audit.ListAuditEvents in '..\..\src\application\Blueprint.Application.Audit.ListAuditEvents.pas',
  Blueprint.Application.Logs.ListSystemLogs in '..\..\src\application\Blueprint.Application.Logs.ListSystemLogs.pas',
  Blueprint.Domain.Tests in 'Blueprint.Domain.Tests.pas',
  Blueprint.Application.Tests in 'Blueprint.Application.Tests.pas',
  Blueprint.Management.Tests in 'Blueprint.Management.Tests.pas',
  Blueprint.Tests.LeakMonitor in 'Blueprint.Tests.LeakMonitor.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
begin
  ReportMemoryLeaksOnShutdown := True; // console: report goes to stderr
  UseAllocationLeakMonitor;
  try
    TDUnitX.CheckCommandLine;
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    Runner.AddLogger(TDUnitXConsoleLogger.Create(True));
    Results := Runner.Execute;
    if (not Results.AllPassed) or (Results.MemoryLeakCount > 0) then
      ExitCode := 1;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 2;
    end;
  end;
end.
