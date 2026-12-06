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
  Blueprint.Application.Customers in '..\..\src\application\Blueprint.Application.Customers.pas',
  Blueprint.Domain.Management in '..\..\src\domain\Blueprint.Domain.Management.pas',
  Blueprint.Application.Administration in '..\..\src\application\Blueprint.Application.Administration.pas',
  Blueprint.Domain.Tests in 'Blueprint.Domain.Tests.pas',
  Blueprint.Application.Tests in 'Blueprint.Application.Tests.pas',
  Blueprint.Management.Tests in 'Blueprint.Management.Tests.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
begin
  try
    TDUnitX.CheckCommandLine;
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    Runner.AddLogger(TDUnitXConsoleLogger.Create(True));
    Results := Runner.Execute;
    if not Results.AllPassed then
      ExitCode := 1;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 2;
    end;
  end;
end.
