program Blueprint.Api.Tests;

{$APPTYPE CONSOLE}

// API-ring tests that need Dext but no database: experimental verification of
// the pinned Dext lifecycles (O7) and, later, controller tests with fake use
// cases. Controllers are exercised over a loopback-only host.

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  Blueprint.Api.Server.Host in '..\..\src\api\Blueprint.Api.Server.Host.pas',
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
