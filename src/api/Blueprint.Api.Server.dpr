program Blueprint.Api.Server;

{$APPTYPE CONSOLE}

// Composition root for the HTTP API. Dext scans the attribute controllers,
// the scope middleware owns the per-request persistence context, and the
// loopback host keeps the socket bound to 127.0.0.1.

uses
  System.SysUtils,
  Dext.Web,
  Dext.Web.Interfaces,
  Dext.OpenAPI.Generator,
  Dext.Swagger.Middleware,
  Blueprint.Api.Scope,
  Blueprint.Api.Transport,
  Blueprint.Api.Middleware,
  Blueprint.Api.Server.Host,
  Blueprint.Api.Controllers.Health,
  Blueprint.Api.Controllers.Auth,
  Blueprint.Api.Controllers.Customers,
  Blueprint.Api.Controllers.Users,
  Blueprint.Api.Controllers.Roles,
  Blueprint.Api.Controllers.Observability,
  Blueprint.Api.Controllers.Preferences,
  Blueprint.Infrastructure.Persistence;

var
  Port: Integer;
  DbPath, ClientLib, SeedLogin, SeedPassword: string;
  App: IWebApplication;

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
    Scope.Bootstrap.Execute(SeedLogin, SeedPassword);
  finally
    Scope.Free;
  end;
  Writeln('Administrator account created. Remove BLUEPRINT_ADMIN_PASSWORD from the environment.');
end;

begin
  {$IFDEF DEBUG}
  // Development builds report leaked objects on stderr when the server exits.
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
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

  App := WebApplication;
  App.Services.AddControllers;

  // Registered first: the scope middleware is the outermost layer, so every
  // request owns its persistence context and every failure is serialized.
  // Unwrap exposes the IApplicationBuilder overload that accepts a middleware
  // instance; the TAppBuilder record helper only forwards TClass overloads.
  App.Builder.Unwrap.UseMiddleware(TApiScopeMiddleware.Create('blueprint'));

  // MapControllers must precede UseSwagger: the Swagger middleware caches the
  // routes registered so far when it is constructed.
  App.MapControllers;
  TSwaggerExtensions.UseSwagger(App.Builder, TOpenAPIOptions.Default);

  // Dext's bundled Indy host binds every interface; the public surface must
  // stay on loopback only.
  App.UseServerFactory(LoopbackServerFactory());

  LogStartup;
  Writeln('Blueprint API at http://127.0.0.1:', Port, ' (loopback only)');
  App.Run(Port);
end.
