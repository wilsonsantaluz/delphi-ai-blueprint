program Blueprint.Desktop;

uses
  System.Classes,
  System.SysUtils,
  Vcl.Forms,
  RhemaVCL.Controls,
  RhemaVCL.DataGrid,
  RhemaVCL.Dialog,
  Blueprint.Desktop.Audit.Controller in 'Audit\Blueprint.Desktop.Audit.Controller.pas',
  Blueprint.Desktop.Audit.Gateway in 'Audit\Blueprint.Desktop.Audit.Gateway.pas',
  Blueprint.Desktop.Audit.List in 'Audit\Blueprint.Desktop.Audit.List.pas' {AuditList},
  Blueprint.Desktop.Modules in 'Blueprint.Desktop.Modules.pas',
  Blueprint.Desktop.Core.Errors in 'Core\Blueprint.Desktop.Core.Errors.pas',
  Blueprint.Desktop.Core.Grid in 'Core\Blueprint.Desktop.Core.Grid.pas',
  Blueprint.Desktop.Core.Http in 'Core\Blueprint.Desktop.Core.Http.pas',
  Blueprint.Desktop.Core.MetricCard in 'Core\Blueprint.Desktop.Core.MetricCard.pas',
  Blueprint.Desktop.Core.Modules in 'Core\Blueprint.Desktop.Core.Modules.pas',
  Blueprint.Desktop.Core.NativeTheme in 'Core\Blueprint.Desktop.Core.NativeTheme.pas',
  Blueprint.Desktop.Core.NavButton in 'Core\Blueprint.Desktop.Core.NavButton.pas',
  Blueprint.Desktop.Core.Paging in 'Core\Blueprint.Desktop.Core.Paging.pas',
  Blueprint.Desktop.Core.Records in 'Core\Blueprint.Desktop.Core.Records.pas',
  Blueprint.Desktop.Core.Screens in 'Core\Blueprint.Desktop.Core.Screens.pas',
  Blueprint.Desktop.Core.Session in 'Core\Blueprint.Desktop.Core.Session.pas',
  Blueprint.Desktop.Customers.Controller in 'Customers\Blueprint.Desktop.Customers.Controller.pas',
  Blueprint.Desktop.Customers.Frame in 'Customers\Blueprint.Desktop.Customers.Frame.pas' {CustomersFrame},
  Blueprint.Desktop.Customers.Gateway in 'Customers\Blueprint.Desktop.Customers.Gateway.pas',
  Blueprint.Desktop.Dashboard.Controller in 'Dashboard\Blueprint.Desktop.Dashboard.Controller.pas',
  Blueprint.Desktop.Dashboard.Gateway in 'Dashboard\Blueprint.Desktop.Dashboard.Gateway.pas',
  Blueprint.Desktop.Dashboard.View in 'Dashboard\Blueprint.Desktop.Dashboard.View.pas' {DashboardView},
  Blueprint.Desktop.Logs.Controller in 'Logs\Blueprint.Desktop.Logs.Controller.pas',
  Blueprint.Desktop.Logs.Gateway in 'Logs\Blueprint.Desktop.Logs.Gateway.pas',
  Blueprint.Desktop.Logs.List in 'Logs\Blueprint.Desktop.Logs.List.pas' {LogsList},
  Blueprint.Desktop.Roles.Controller in 'Roles\Blueprint.Desktop.Roles.Controller.pas',
  Blueprint.Desktop.Roles.Frame in 'Roles\Blueprint.Desktop.Roles.Frame.pas' {RolesFrame},
  Blueprint.Desktop.Roles.Gateway in 'Roles\Blueprint.Desktop.Roles.Gateway.pas',
  Blueprint.Desktop.Settings.Controller in 'Settings\Blueprint.Desktop.Settings.Controller.pas',
  Blueprint.Desktop.Settings.Gateway in 'Settings\Blueprint.Desktop.Settings.Gateway.pas',
  Blueprint.Desktop.Settings.View in 'Settings\Blueprint.Desktop.Settings.View.pas' {SettingsView},
  Blueprint.Desktop.Shell.Login.Controller in 'Shell\Blueprint.Desktop.Shell.Login.Controller.pas',
  Blueprint.Desktop.Shell.Login in 'Shell\Blueprint.Desktop.Shell.Login.pas' {LoginForm},
  Blueprint.Desktop.Shell.Main in 'Shell\Blueprint.Desktop.Shell.Main.pas' {BlueprintMainForm},
  Blueprint.Desktop.Shell.Session in 'Shell\Blueprint.Desktop.Shell.Session.pas',
  Blueprint.Desktop.Users.Controller in 'Users\Blueprint.Desktop.Users.Controller.pas',
  Blueprint.Desktop.Users.Frame in 'Users\Blueprint.Desktop.Users.Frame.pas' {UsersFrame},
  Blueprint.Desktop.Users.Gateway in 'Users\Blueprint.Desktop.Users.Gateway.pas';

// Windows visual styles for the native controls (combo, checkbox, scrollbars).
{$R 'Blueprint.Desktop.Themes.res'}

// Composition root of the desktop: it owns the API connection and the module
// registry, and borrows them to the shell, which borrows them to each screen.

var
  Connection: TApiConnection;
  Modules: TModuleRegistry;
  Session: TSessionInfo;

begin
  { Rhema VCL only registers its controls for the IDE. Register them here so
    the DFM streamer can instantiate them in a source-based runtime build. }
  RegisterClasses([TRhemCard, TRhemButton, TRhemStatusIndicator,
    TRhemSearchBox, TRhemPagination, TRhemFormField, TRhemDataGrid,
    TBlueprintNavButton, TBlueprintMetricCard]);

  {$IFDEF DEBUG}
  // Development builds report leaked objects when the process exits.
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Delphi AI Blueprint';

  Connection := TApiConnection.Create(ResolveApiBaseUrl);
  Modules := TModuleRegistry.Create;
  try
    RegisterModules(Modules);
    if not ShowLoginDialog(Connection, Session) then Exit;
    Application.CreateForm(TBlueprintMainForm, BlueprintMainForm);
    BlueprintMainForm.Configure(Connection, Session, Modules);
    Application.Run;
  finally
    // Free the borrowers first: Application would otherwise destroy the form
    // during unit finalization, after the connection and registry are gone.
    FreeAndNil(BlueprintMainForm);
    Modules.Free;
    Connection.Free;
  end;
end.
