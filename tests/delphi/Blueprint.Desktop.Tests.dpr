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
  Blueprint.Tests.LeakMonitor in 'Blueprint.Tests.LeakMonitor.pas',
  Blueprint.Desktop.Ownership.Tests in 'Blueprint.Desktop.Ownership.Tests.pas';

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
