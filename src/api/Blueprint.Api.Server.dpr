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
  Blueprint.Domain.Audit.Events in '..\domain\Audit\Blueprint.Domain.Audit.Events.pas',
  Blueprint.Domain.Core.Audit in '..\domain\Core\Blueprint.Domain.Core.Audit.pas',
  Blueprint.Domain.Core.Errors in '..\domain\Core\Blueprint.Domain.Core.Errors.pas',
  Blueprint.Domain.Core.Identity in '..\domain\Core\Blueprint.Domain.Core.Identity.pas',
  Blueprint.Domain.Core.Paging in '..\domain\Core\Blueprint.Domain.Core.Paging.pas',
  Blueprint.Domain.Core.Persistence in '..\domain\Core\Blueprint.Domain.Core.Persistence.pas',
  Blueprint.Domain.Customers.Customer in '..\domain\Customers\Blueprint.Domain.Customers.Customer.pas',
  Blueprint.Domain.Customers.Repository in '..\domain\Customers\Blueprint.Domain.Customers.Repository.pas',
  Blueprint.Domain.Dashboard.Counts in '..\domain\Dashboard\Blueprint.Domain.Dashboard.Counts.pas',
  Blueprint.Domain.Identity.Permissions in '..\domain\Identity\Blueprint.Domain.Identity.Permissions.pas',
  Blueprint.Domain.Identity.Sessions in '..\domain\Identity\Blueprint.Domain.Identity.Sessions.pas',
  Blueprint.Domain.Logs.SystemLog in '..\domain\Logs\Blueprint.Domain.Logs.SystemLog.pas',
  Blueprint.Domain.Preferences.Repository in '..\domain\Preferences\Blueprint.Domain.Preferences.Repository.pas',
  Blueprint.Domain.Roles.Repository in '..\domain\Roles\Blueprint.Domain.Roles.Repository.pas',
  Blueprint.Domain.Roles.Role in '..\domain\Roles\Blueprint.Domain.Roles.Role.pas',
  Blueprint.Domain.Users.Account in '..\domain\Users\Blueprint.Domain.Users.Account.pas',
  Blueprint.Domain.Users.Repository in '..\domain\Users\Blueprint.Domain.Users.Repository.pas',
  Blueprint.Application.Audit.ListAuditEvents in '..\application\Audit\Blueprint.Application.Audit.ListAuditEvents.pas',
  Blueprint.Application.Audit.Types in '..\application\Audit\Blueprint.Application.Audit.Types.pas',
  Blueprint.Application.Bootstrap.BootstrapAdministrator in '..\application\Bootstrap\Blueprint.Application.Bootstrap.BootstrapAdministrator.pas',
  Blueprint.Application.Core.Authorization in '..\application\Core\Blueprint.Application.Core.Authorization.pas',
  Blueprint.Application.Core.Transactions in '..\application\Core\Blueprint.Application.Core.Transactions.pas',
  Blueprint.Application.Customers.CreateCustomer in '..\application\Customers\Blueprint.Application.Customers.CreateCustomer.pas',
  Blueprint.Application.Customers.DeleteCustomer in '..\application\Customers\Blueprint.Application.Customers.DeleteCustomer.pas',
  Blueprint.Application.Customers.GetCustomer in '..\application\Customers\Blueprint.Application.Customers.GetCustomer.pas',
  Blueprint.Application.Customers.ListCustomers in '..\application\Customers\Blueprint.Application.Customers.ListCustomers.pas',
  Blueprint.Application.Customers.Types in '..\application\Customers\Blueprint.Application.Customers.Types.pas',
  Blueprint.Application.Customers.UpdateCustomer in '..\application\Customers\Blueprint.Application.Customers.UpdateCustomer.pas',
  Blueprint.Application.Dashboard.GetDashboard in '..\application\Dashboard\Blueprint.Application.Dashboard.GetDashboard.pas',
  Blueprint.Application.Dashboard.Types in '..\application\Dashboard\Blueprint.Application.Dashboard.Types.pas',
  Blueprint.Application.Identity.Authenticate in '..\application\Identity\Blueprint.Application.Identity.Authenticate.pas',
  Blueprint.Application.Identity.Login in '..\application\Identity\Blueprint.Application.Identity.Login.pas',
  Blueprint.Application.Identity.Logout in '..\application\Identity\Blueprint.Application.Identity.Logout.pas',
  Blueprint.Application.Identity.Types in '..\application\Identity\Blueprint.Application.Identity.Types.pas',
  Blueprint.Application.Logs.ListSystemLogs in '..\application\Logs\Blueprint.Application.Logs.ListSystemLogs.pas',
  Blueprint.Application.Logs.Types in '..\application\Logs\Blueprint.Application.Logs.Types.pas',
  Blueprint.Application.Preferences.GetPreferences in '..\application\Preferences\Blueprint.Application.Preferences.GetPreferences.pas',
  Blueprint.Application.Preferences.SavePreferences in '..\application\Preferences\Blueprint.Application.Preferences.SavePreferences.pas',
  Blueprint.Application.Preferences.Types in '..\application\Preferences\Blueprint.Application.Preferences.Types.pas',
  Blueprint.Application.Roles.CreateRole in '..\application\Roles\Blueprint.Application.Roles.CreateRole.pas',
  Blueprint.Application.Roles.DeleteRole in '..\application\Roles\Blueprint.Application.Roles.DeleteRole.pas',
  Blueprint.Application.Roles.ListRoles in '..\application\Roles\Blueprint.Application.Roles.ListRoles.pas',
  Blueprint.Application.Roles.Types in '..\application\Roles\Blueprint.Application.Roles.Types.pas',
  Blueprint.Application.Roles.UpdateRole in '..\application\Roles\Blueprint.Application.Roles.UpdateRole.pas',
  Blueprint.Application.Roles.Validation in '..\application\Roles\Blueprint.Application.Roles.Validation.pas',
  Blueprint.Application.Users.CreateUser in '..\application\Users\Blueprint.Application.Users.CreateUser.pas',
  Blueprint.Application.Users.DeleteUser in '..\application\Users\Blueprint.Application.Users.DeleteUser.pas',
  Blueprint.Application.Users.ListUsers in '..\application\Users\Blueprint.Application.Users.ListUsers.pas',
  Blueprint.Application.Users.Types in '..\application\Users\Blueprint.Application.Users.Types.pas',
  Blueprint.Application.Users.UpdateUser in '..\application\Users\Blueprint.Application.Users.UpdateUser.pas',
  Blueprint.Application.Users.Validation in '..\application\Users\Blueprint.Application.Users.Validation.pas',
  Blueprint.Infrastructure.Management in '..\infrastructure\Blueprint.Infrastructure.Management.pas',
  Blueprint.Infrastructure.Passwords in '..\infrastructure\Blueprint.Infrastructure.Passwords.pas',
  Blueprint.Infrastructure.Persistence in '..\infrastructure\Blueprint.Infrastructure.Persistence.pas',
  Blueprint.Api.Contracts in 'Blueprint.Api.Contracts.pas',
  Blueprint.Api.Controllers.Auth in 'Blueprint.Api.Controllers.Auth.pas',
  Blueprint.Api.Controllers.Customers in 'Blueprint.Api.Controllers.Customers.pas',
  Blueprint.Api.Controllers.Health in 'Blueprint.Api.Controllers.Health.pas',
  Blueprint.Api.Controllers.Observability in 'Blueprint.Api.Controllers.Observability.pas',
  Blueprint.Api.Controllers.Preferences in 'Blueprint.Api.Controllers.Preferences.pas',
  Blueprint.Api.Controllers.Roles in 'Blueprint.Api.Controllers.Roles.pas',
  Blueprint.Api.Controllers.Users in 'Blueprint.Api.Controllers.Users.pas',
  Blueprint.Api.Errors in 'Blueprint.Api.Errors.pas',
  Blueprint.Api.Middleware in 'Blueprint.Api.Middleware.pas',
  Blueprint.Api.Scope in 'Blueprint.Api.Scope.pas',
  Blueprint.Api.Server.Host in 'Blueprint.Api.Server.Host.pas',
  Blueprint.Api.Transport in 'Blueprint.Api.Transport.pas';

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
