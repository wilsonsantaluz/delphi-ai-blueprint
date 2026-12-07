program Blueprint.Api.Tests;

{$APPTYPE CONSOLE}

// API-ring tests that need Dext but no database: experimental verification of
// the pinned Dext lifecycles (O7) and, later, controller tests with fake use
// cases. Controllers are exercised over a loopback-only host.

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  Blueprint.Domain.Audit.Events in '..\..\src\domain\Audit\Blueprint.Domain.Audit.Events.pas',
  Blueprint.Domain.Core.Audit in '..\..\src\domain\Core\Blueprint.Domain.Core.Audit.pas',
  Blueprint.Domain.Core.Errors in '..\..\src\domain\Core\Blueprint.Domain.Core.Errors.pas',
  Blueprint.Domain.Core.Identity in '..\..\src\domain\Core\Blueprint.Domain.Core.Identity.pas',
  Blueprint.Domain.Core.Paging in '..\..\src\domain\Core\Blueprint.Domain.Core.Paging.pas',
  Blueprint.Domain.Core.Persistence in '..\..\src\domain\Core\Blueprint.Domain.Core.Persistence.pas',
  Blueprint.Domain.Customers.Customer in '..\..\src\domain\Customers\Blueprint.Domain.Customers.Customer.pas',
  Blueprint.Domain.Customers.Repository in '..\..\src\domain\Customers\Blueprint.Domain.Customers.Repository.pas',
  Blueprint.Domain.Dashboard.Counts in '..\..\src\domain\Dashboard\Blueprint.Domain.Dashboard.Counts.pas',
  Blueprint.Domain.Identity.Permissions in '..\..\src\domain\Identity\Blueprint.Domain.Identity.Permissions.pas',
  Blueprint.Domain.Identity.Sessions in '..\..\src\domain\Identity\Blueprint.Domain.Identity.Sessions.pas',
  Blueprint.Domain.Logs.SystemLog in '..\..\src\domain\Logs\Blueprint.Domain.Logs.SystemLog.pas',
  Blueprint.Domain.Preferences.Repository in '..\..\src\domain\Preferences\Blueprint.Domain.Preferences.Repository.pas',
  Blueprint.Domain.Roles.Repository in '..\..\src\domain\Roles\Blueprint.Domain.Roles.Repository.pas',
  Blueprint.Domain.Roles.Role in '..\..\src\domain\Roles\Blueprint.Domain.Roles.Role.pas',
  Blueprint.Domain.Users.Account in '..\..\src\domain\Users\Blueprint.Domain.Users.Account.pas',
  Blueprint.Domain.Users.Repository in '..\..\src\domain\Users\Blueprint.Domain.Users.Repository.pas',
  Blueprint.Application.Audit.ListAuditEvents in '..\..\src\application\Audit\Blueprint.Application.Audit.ListAuditEvents.pas',
  Blueprint.Application.Audit.Types in '..\..\src\application\Audit\Blueprint.Application.Audit.Types.pas',
  Blueprint.Application.Bootstrap.BootstrapAdministrator in '..\..\src\application\Bootstrap\Blueprint.Application.Bootstrap.BootstrapAdministrator.pas',
  Blueprint.Application.Core.Authorization in '..\..\src\application\Core\Blueprint.Application.Core.Authorization.pas',
  Blueprint.Application.Core.Transactions in '..\..\src\application\Core\Blueprint.Application.Core.Transactions.pas',
  Blueprint.Application.Customers.CreateCustomer in '..\..\src\application\Customers\Blueprint.Application.Customers.CreateCustomer.pas',
  Blueprint.Application.Customers.DeleteCustomer in '..\..\src\application\Customers\Blueprint.Application.Customers.DeleteCustomer.pas',
  Blueprint.Application.Customers.GetCustomer in '..\..\src\application\Customers\Blueprint.Application.Customers.GetCustomer.pas',
  Blueprint.Application.Customers.ListCustomers in '..\..\src\application\Customers\Blueprint.Application.Customers.ListCustomers.pas',
  Blueprint.Application.Customers.Types in '..\..\src\application\Customers\Blueprint.Application.Customers.Types.pas',
  Blueprint.Application.Customers.UpdateCustomer in '..\..\src\application\Customers\Blueprint.Application.Customers.UpdateCustomer.pas',
  Blueprint.Application.Dashboard.GetDashboard in '..\..\src\application\Dashboard\Blueprint.Application.Dashboard.GetDashboard.pas',
  Blueprint.Application.Dashboard.Types in '..\..\src\application\Dashboard\Blueprint.Application.Dashboard.Types.pas',
  Blueprint.Application.Identity.Authenticate in '..\..\src\application\Identity\Blueprint.Application.Identity.Authenticate.pas',
  Blueprint.Application.Identity.Login in '..\..\src\application\Identity\Blueprint.Application.Identity.Login.pas',
  Blueprint.Application.Identity.Logout in '..\..\src\application\Identity\Blueprint.Application.Identity.Logout.pas',
  Blueprint.Application.Identity.Types in '..\..\src\application\Identity\Blueprint.Application.Identity.Types.pas',
  Blueprint.Application.Logs.ListSystemLogs in '..\..\src\application\Logs\Blueprint.Application.Logs.ListSystemLogs.pas',
  Blueprint.Application.Logs.Types in '..\..\src\application\Logs\Blueprint.Application.Logs.Types.pas',
  Blueprint.Application.Preferences.GetPreferences in '..\..\src\application\Preferences\Blueprint.Application.Preferences.GetPreferences.pas',
  Blueprint.Application.Preferences.SavePreferences in '..\..\src\application\Preferences\Blueprint.Application.Preferences.SavePreferences.pas',
  Blueprint.Application.Preferences.Types in '..\..\src\application\Preferences\Blueprint.Application.Preferences.Types.pas',
  Blueprint.Application.Roles.CreateRole in '..\..\src\application\Roles\Blueprint.Application.Roles.CreateRole.pas',
  Blueprint.Application.Roles.DeleteRole in '..\..\src\application\Roles\Blueprint.Application.Roles.DeleteRole.pas',
  Blueprint.Application.Roles.ListRoles in '..\..\src\application\Roles\Blueprint.Application.Roles.ListRoles.pas',
  Blueprint.Application.Roles.Types in '..\..\src\application\Roles\Blueprint.Application.Roles.Types.pas',
  Blueprint.Application.Roles.UpdateRole in '..\..\src\application\Roles\Blueprint.Application.Roles.UpdateRole.pas',
  Blueprint.Application.Roles.Validation in '..\..\src\application\Roles\Blueprint.Application.Roles.Validation.pas',
  Blueprint.Application.Users.CreateUser in '..\..\src\application\Users\Blueprint.Application.Users.CreateUser.pas',
  Blueprint.Application.Users.DeleteUser in '..\..\src\application\Users\Blueprint.Application.Users.DeleteUser.pas',
  Blueprint.Application.Users.ListUsers in '..\..\src\application\Users\Blueprint.Application.Users.ListUsers.pas',
  Blueprint.Application.Users.Types in '..\..\src\application\Users\Blueprint.Application.Users.Types.pas',
  Blueprint.Application.Users.UpdateUser in '..\..\src\application\Users\Blueprint.Application.Users.UpdateUser.pas',
  Blueprint.Application.Users.Validation in '..\..\src\application\Users\Blueprint.Application.Users.Validation.pas',
  Blueprint.Infrastructure.Management in '..\..\src\infrastructure\Blueprint.Infrastructure.Management.pas',
  Blueprint.Infrastructure.Passwords in '..\..\src\infrastructure\Blueprint.Infrastructure.Passwords.pas',
  Blueprint.Infrastructure.Persistence in '..\..\src\infrastructure\Blueprint.Infrastructure.Persistence.pas',
  Blueprint.Api.Contracts in '..\..\src\api\Blueprint.Api.Contracts.pas',
  Blueprint.Api.Controllers.Auth in '..\..\src\api\Blueprint.Api.Controllers.Auth.pas',
  Blueprint.Api.Controllers.Customers in '..\..\src\api\Blueprint.Api.Controllers.Customers.pas',
  Blueprint.Api.Controllers.Health in '..\..\src\api\Blueprint.Api.Controllers.Health.pas',
  Blueprint.Api.Controllers.Observability in '..\..\src\api\Blueprint.Api.Controllers.Observability.pas',
  Blueprint.Api.Controllers.Preferences in '..\..\src\api\Blueprint.Api.Controllers.Preferences.pas',
  Blueprint.Api.Controllers.Roles in '..\..\src\api\Blueprint.Api.Controllers.Roles.pas',
  Blueprint.Api.Controllers.Users in '..\..\src\api\Blueprint.Api.Controllers.Users.pas',
  Blueprint.Api.Errors in '..\..\src\api\Blueprint.Api.Errors.pas',
  Blueprint.Api.Middleware in '..\..\src\api\Blueprint.Api.Middleware.pas',
  Blueprint.Api.Scope in '..\..\src\api\Blueprint.Api.Scope.pas',
  Blueprint.Api.Server.Host in '..\..\src\api\Blueprint.Api.Server.Host.pas',
  Blueprint.Api.Transport in '..\..\src\api\Blueprint.Api.Transport.pas',
  Blueprint.Tests.LeakMonitor in 'Blueprint.Tests.LeakMonitor.pas',
  Blueprint.Api.Lifecycle.Tests in 'Blueprint.Api.Lifecycle.Tests.pas';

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
