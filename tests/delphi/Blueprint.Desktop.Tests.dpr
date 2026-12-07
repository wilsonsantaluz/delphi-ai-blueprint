program Blueprint.Desktop.Tests;

{$APPTYPE CONSOLE}

// Desktop-ring tests. Screens are created from their DFM without a parent and
// are never shown: no window, no message loop, no mouse/keyboard automation.
// Visual review stays manual (AGENTS.md).

uses
  System.Classes,
  Vcl.Forms,
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  RhemaVCL.Controls,
  RhemaVCL.DataGrid,
  Blueprint.Desktop.Audit.Controller in '..\..\src\desktop\Audit\Blueprint.Desktop.Audit.Controller.pas',
  Blueprint.Desktop.Audit.Gateway in '..\..\src\desktop\Audit\Blueprint.Desktop.Audit.Gateway.pas',
  Blueprint.Desktop.Audit.List in '..\..\src\desktop\Audit\Blueprint.Desktop.Audit.List.pas' {AuditList},
  Blueprint.Desktop.Modules in '..\..\src\desktop\Blueprint.Desktop.Modules.pas',
  Blueprint.Desktop.Core.Errors in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Errors.pas',
  Blueprint.Desktop.Core.Grid in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Grid.pas',
  Blueprint.Desktop.Core.Http in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Http.pas',
  Blueprint.Desktop.Core.MetricCard in '..\..\src\desktop\Core\Blueprint.Desktop.Core.MetricCard.pas',
  Blueprint.Desktop.Core.Modules in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Modules.pas',
  Blueprint.Desktop.Core.NativeTheme in '..\..\src\desktop\Core\Blueprint.Desktop.Core.NativeTheme.pas',
  Blueprint.Desktop.Core.NavButton in '..\..\src\desktop\Core\Blueprint.Desktop.Core.NavButton.pas',
  Blueprint.Desktop.Core.Paging in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Paging.pas',
  Blueprint.Desktop.Core.Records in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Records.pas',
  Blueprint.Desktop.Core.Screens in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Screens.pas',
  Blueprint.Desktop.Core.Session in '..\..\src\desktop\Core\Blueprint.Desktop.Core.Session.pas',
  Blueprint.Desktop.Customers.Controller in '..\..\src\desktop\Customers\Blueprint.Desktop.Customers.Controller.pas',
  Blueprint.Desktop.Customers.Frame in '..\..\src\desktop\Customers\Blueprint.Desktop.Customers.Frame.pas' {CustomersFrame},
  Blueprint.Desktop.Customers.Gateway in '..\..\src\desktop\Customers\Blueprint.Desktop.Customers.Gateway.pas',
  Blueprint.Desktop.Dashboard.Controller in '..\..\src\desktop\Dashboard\Blueprint.Desktop.Dashboard.Controller.pas',
  Blueprint.Desktop.Dashboard.Gateway in '..\..\src\desktop\Dashboard\Blueprint.Desktop.Dashboard.Gateway.pas',
  Blueprint.Desktop.Dashboard.View in '..\..\src\desktop\Dashboard\Blueprint.Desktop.Dashboard.View.pas' {DashboardView},
  Blueprint.Desktop.Logs.Controller in '..\..\src\desktop\Logs\Blueprint.Desktop.Logs.Controller.pas',
  Blueprint.Desktop.Logs.Gateway in '..\..\src\desktop\Logs\Blueprint.Desktop.Logs.Gateway.pas',
  Blueprint.Desktop.Logs.List in '..\..\src\desktop\Logs\Blueprint.Desktop.Logs.List.pas' {LogsList},
  Blueprint.Desktop.Roles.Controller in '..\..\src\desktop\Roles\Blueprint.Desktop.Roles.Controller.pas',
  Blueprint.Desktop.Roles.Frame in '..\..\src\desktop\Roles\Blueprint.Desktop.Roles.Frame.pas' {RolesFrame},
  Blueprint.Desktop.Roles.Gateway in '..\..\src\desktop\Roles\Blueprint.Desktop.Roles.Gateway.pas',
  Blueprint.Desktop.Settings.Controller in '..\..\src\desktop\Settings\Blueprint.Desktop.Settings.Controller.pas',
  Blueprint.Desktop.Settings.Gateway in '..\..\src\desktop\Settings\Blueprint.Desktop.Settings.Gateway.pas',
  Blueprint.Desktop.Settings.View in '..\..\src\desktop\Settings\Blueprint.Desktop.Settings.View.pas' {SettingsView},
  Blueprint.Desktop.Shell.Login.Controller in '..\..\src\desktop\Shell\Blueprint.Desktop.Shell.Login.Controller.pas',
  Blueprint.Desktop.Shell.Login in '..\..\src\desktop\Shell\Blueprint.Desktop.Shell.Login.pas' {LoginForm},
  Blueprint.Desktop.Shell.Main in '..\..\src\desktop\Shell\Blueprint.Desktop.Shell.Main.pas' {BlueprintMainForm},
  Blueprint.Desktop.Shell.Session in '..\..\src\desktop\Shell\Blueprint.Desktop.Shell.Session.pas',
  Blueprint.Desktop.Users.Controller in '..\..\src\desktop\Users\Blueprint.Desktop.Users.Controller.pas',
  Blueprint.Desktop.Users.Frame in '..\..\src\desktop\Users\Blueprint.Desktop.Users.Frame.pas' {UsersFrame},
  Blueprint.Desktop.Users.Gateway in '..\..\src\desktop\Users\Blueprint.Desktop.Users.Gateway.pas',
  Blueprint.Tests.LeakMonitor in 'Blueprint.Tests.LeakMonitor.pas',
  Blueprint.Desktop.Ownership.Tests in 'Blueprint.Desktop.Ownership.Tests.pas',
  Blueprint.Desktop.Controllers.Tests in 'Blueprint.Desktop.Controllers.Tests.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  AppWindow: THandle;
begin
  ReportMemoryLeaksOnShutdown := True; // console: report goes to stderr
  // Same runtime registration as Blueprint.Desktop.dpr: the DFM streamer
  // needs the Rhema control classes.
  RegisterClasses([TRhemCard, TRhemButton, TRhemStatusIndicator,
    TRhemSearchBox, TRhemPagination, TRhemFormField, TRhemDataGrid]);
  // A console process has no Application window; frames without a parent
  // use Application.Handle as their window parent while streaming. Give it a
  // hidden utility window (never shown, no message loop is run).
  AppWindow := AllocateHWnd(nil);
  Application.Handle := AppWindow;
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
  Application.Handle := 0;
  DeallocateHWnd(AppWindow);
end.
