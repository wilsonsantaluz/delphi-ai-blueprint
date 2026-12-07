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
  Blueprint.Infrastructure.Audit.Queries in '..\..\src\infrastructure\Audit\Blueprint.Infrastructure.Audit.Queries.pas',
  Blueprint.Infrastructure.Core.Persistence in '..\..\src\infrastructure\Core\Blueprint.Infrastructure.Core.Persistence.pas',
  Blueprint.Infrastructure.Core.Repository in '..\..\src\infrastructure\Core\Blueprint.Infrastructure.Core.Repository.pas',
  Blueprint.Infrastructure.Customers.Repository in '..\..\src\infrastructure\Customers\Blueprint.Infrastructure.Customers.Repository.pas',
  Blueprint.Infrastructure.Dashboard.Queries in '..\..\src\infrastructure\Dashboard\Blueprint.Infrastructure.Dashboard.Queries.pas',
  Blueprint.Infrastructure.Identity.Passwords in '..\..\src\infrastructure\Identity\Blueprint.Infrastructure.Identity.Passwords.pas',
  Blueprint.Infrastructure.Identity.Repository in '..\..\src\infrastructure\Identity\Blueprint.Infrastructure.Identity.Repository.pas',
  Blueprint.Infrastructure.Logs.Repository in '..\..\src\infrastructure\Logs\Blueprint.Infrastructure.Logs.Repository.pas',
  Blueprint.Infrastructure.Preferences.Repository in '..\..\src\infrastructure\Preferences\Blueprint.Infrastructure.Preferences.Repository.pas',
  Blueprint.Infrastructure.Roles.Repository in '..\..\src\infrastructure\Roles\Blueprint.Infrastructure.Roles.Repository.pas',
  Blueprint.Infrastructure.Users.Repository in '..\..\src\infrastructure\Users\Blueprint.Infrastructure.Users.Repository.pas',
  Blueprint.Api.Audit.Contracts in '..\..\src\api\Audit\Blueprint.Api.Audit.Contracts.pas',
  Blueprint.Api.Audit.Controller in '..\..\src\api\Audit\Blueprint.Api.Audit.Controller.pas',
  Blueprint.Api.Audit.Module in '..\..\src\api\Audit\Blueprint.Api.Audit.Module.pas',
  Blueprint.Api.Modules in '..\..\src\api\Blueprint.Api.Modules.pas',
  Blueprint.Api.Bootstrap.Module in '..\..\src\api\Bootstrap\Blueprint.Api.Bootstrap.Module.pas',
  Blueprint.Api.Core.Errors in '..\..\src\api\Core\Blueprint.Api.Core.Errors.pas',
  Blueprint.Api.Core.Host in '..\..\src\api\Core\Blueprint.Api.Core.Host.pas',
  Blueprint.Api.Core.Middleware in '..\..\src\api\Core\Blueprint.Api.Core.Middleware.pas',
  Blueprint.Api.Core.RequestContext in '..\..\src\api\Core\Blueprint.Api.Core.RequestContext.pas',
  Blueprint.Api.Core.Transport in '..\..\src\api\Core\Blueprint.Api.Core.Transport.pas',
  Blueprint.Api.Customers.Contracts in '..\..\src\api\Customers\Blueprint.Api.Customers.Contracts.pas',
  Blueprint.Api.Customers.Controller in '..\..\src\api\Customers\Blueprint.Api.Customers.Controller.pas',
  Blueprint.Api.Customers.Module in '..\..\src\api\Customers\Blueprint.Api.Customers.Module.pas',
  Blueprint.Api.Dashboard.Contracts in '..\..\src\api\Dashboard\Blueprint.Api.Dashboard.Contracts.pas',
  Blueprint.Api.Dashboard.Controller in '..\..\src\api\Dashboard\Blueprint.Api.Dashboard.Controller.pas',
  Blueprint.Api.Dashboard.Module in '..\..\src\api\Dashboard\Blueprint.Api.Dashboard.Module.pas',
  Blueprint.Api.Health.Controller in '..\..\src\api\Health\Blueprint.Api.Health.Controller.pas',
  Blueprint.Api.Identity.Contracts in '..\..\src\api\Identity\Blueprint.Api.Identity.Contracts.pas',
  Blueprint.Api.Identity.Controller in '..\..\src\api\Identity\Blueprint.Api.Identity.Controller.pas',
  Blueprint.Api.Identity.Module in '..\..\src\api\Identity\Blueprint.Api.Identity.Module.pas',
  Blueprint.Api.Logs.Contracts in '..\..\src\api\Logs\Blueprint.Api.Logs.Contracts.pas',
  Blueprint.Api.Logs.Controller in '..\..\src\api\Logs\Blueprint.Api.Logs.Controller.pas',
  Blueprint.Api.Logs.Module in '..\..\src\api\Logs\Blueprint.Api.Logs.Module.pas',
  Blueprint.Api.Preferences.Contracts in '..\..\src\api\Preferences\Blueprint.Api.Preferences.Contracts.pas',
  Blueprint.Api.Preferences.Controller in '..\..\src\api\Preferences\Blueprint.Api.Preferences.Controller.pas',
  Blueprint.Api.Preferences.Module in '..\..\src\api\Preferences\Blueprint.Api.Preferences.Module.pas',
  Blueprint.Api.Roles.Contracts in '..\..\src\api\Roles\Blueprint.Api.Roles.Contracts.pas',
  Blueprint.Api.Roles.Controller in '..\..\src\api\Roles\Blueprint.Api.Roles.Controller.pas',
  Blueprint.Api.Roles.Module in '..\..\src\api\Roles\Blueprint.Api.Roles.Module.pas',
  Blueprint.Api.Users.Contracts in '..\..\src\api\Users\Blueprint.Api.Users.Contracts.pas',
  Blueprint.Api.Users.Controller in '..\..\src\api\Users\Blueprint.Api.Users.Controller.pas',
  Blueprint.Api.Users.Module in '..\..\src\api\Users\Blueprint.Api.Users.Module.pas',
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
