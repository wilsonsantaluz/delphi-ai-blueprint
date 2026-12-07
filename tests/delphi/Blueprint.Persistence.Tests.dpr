program Blueprint.Persistence.Tests;
{$APPTYPE CONSOLE}
uses
  System.SysUtils, System.IOUtils, DUnitX.TestFramework, DUnitX.Loggers.Console,
  Blueprint.Infrastructure.Persistence,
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
