program Blueprint.Api.Server;

{$APPTYPE CONSOLE}

// Composition root for the HTTP API. The connection name is registered once at
// startup; every request builds its own persistence scope and transaction.

uses
  System.SysUtils,
  Horse,
  Blueprint.Api.Common,
  Blueprint.Api.Scope,
  Blueprint.Api.Routes,
  Blueprint.Infrastructure.Persistence;

var
  Port: Integer;
  DbPath, ClientLib, SeedLogin, SeedPassword: string;

procedure LogStartup;
var Scope: TApiScope;
begin
  // A fresh database otherwise has an empty technical log, which makes the
  // logs screen look broken; record the lifecycle event itself.
  Scope := TApiScope.Create('blueprint', '', NewCorrelationId);
  try
    Scope.LogEvent('INFO', 'server.starting', 'Blueprint API listening on 127.0.0.1:' + IntToStr(Port));
  finally
    Scope.Free;
  end;
end;

procedure BootstrapAdministrator;
var Scope: TApiScope;
begin
  SeedLogin := Trim(GetEnvironmentVariable('BLUEPRINT_ADMIN_LOGIN'));
  SeedPassword := GetEnvironmentVariable('BLUEPRINT_ADMIN_PASSWORD');
  if (SeedLogin = '') or (SeedPassword = '') then
    raise EArgumentException.Create(
      'Bootstrap requires BLUEPRINT_ADMIN_LOGIN and BLUEPRINT_ADMIN_PASSWORD.');
  if Length(SeedPassword) < 12 then
    raise EArgumentException.Create('Bootstrap password must have at least 12 characters.');
  Scope := TApiScope.Create('blueprint', '', NewCorrelationId);
  try
    Scope.SetBootstrapActor;
    Scope.Admin.BootstrapAdmin(SeedLogin, SeedPassword);
  finally
    Scope.Free;
  end;
  Writeln('Administrator account created. Remove BLUEPRINT_ADMIN_PASSWORD from the environment.');
  Flush(Output);
end;

begin
  Port := 8080;
  if (ParamCount > 0) and not SameText(ParamStr(1), '--bootstrap') then
    if not TryStrToInt(ParamStr(1), Port) or (Port < 1) or (Port > 65535) then
      raise EArgumentException.Create('Port must be an integer from 1 to 65535.');

  DbPath := Trim(GetEnvironmentVariable('BLUEPRINT_DB'));
  ClientLib := Trim(GetEnvironmentVariable('BLUEPRINT_FB_CLIENT'));
  if DbPath = '' then
    raise EArgumentException.Create('Set BLUEPRINT_DB to the prepared Firebird database file.');
  if ClientLib = '' then
    raise EArgumentException.Create('Set BLUEPRINT_FB_CLIENT to the verified fbclient.dll path.');
  ConfigurePersistence('blueprint', DbPath, ClientLib);

  if (ParamCount > 0) and SameText(ParamStr(1), '--bootstrap') then
  begin
    BootstrapAdministrator;
    Halt(0);
  end;

  RegisterApiRoutes('blueprint');
  LogStartup;
  Writeln('Blueprint API at http://127.0.0.1:', Port, ' (loopback only)');
  // Redirected stdout is buffered; flush so run-demo.ps1 keeps the banner even
  // when the launcher has to stop the server with Stop-Process.
  Flush(Output);
  THorse.Listen(Port, '127.0.0.1');
end.
