program Blueprint.Persistence.Tests;
{$APPTYPE CONSOLE}
uses
  System.SysUtils,
  System.IOUtils,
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
  Blueprint.Persistence.Tests.Cases in 'Blueprint.Persistence.Tests.Cases.pas',
  Blueprint.Tests.LeakMonitor in 'Blueprint.Tests.LeakMonitor.pas';
var Runner: ITestRunner; Results: IRunResults; AllowedRoot, DatabasePath: string;
begin
  ReportMemoryLeaksOnShutdown := True; // console: report goes to stderr
  UseAllocationLeakMonitor;
  try
    if GetEnvironmentVariable('BLUEPRINT_TEST_DB') = '' then
      raise Exception.Create('BLUEPRINT_TEST_DB must point to a fresh migrated disposable database.');
    AllowedRoot := IncludeTrailingPathDelimiter(TPath.GetFullPath(
      TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\database-tests')));
    DatabasePath := TPath.GetFullPath(GetEnvironmentVariable('BLUEPRINT_TEST_DB'));
    if not DatabasePath.StartsWith(AllowedRoot, True) then
      raise Exception.Create('Only disposable build/database-tests databases are allowed.');
    ConfigurePersistence('BlueprintTests', GetEnvironmentVariable('BLUEPRINT_TEST_DB'),
      GetEnvironmentVariable('BLUEPRINT_FB_CLIENT'));
    Runner := TDUnitX.CreateRunner; Runner.UseRTTI := True;
    Runner.AddLogger(TDUnitXConsoleLogger.Create(True));
    Results := Runner.Execute;
    if (not Results.AllPassed) or (Results.MemoryLeakCount > 0) then ExitCode := 1;
  except on E: Exception do begin Writeln(E.ClassName, ': ', E.Message); ExitCode := 2 end end;
end.
