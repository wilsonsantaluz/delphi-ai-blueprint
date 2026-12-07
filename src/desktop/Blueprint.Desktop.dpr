program Blueprint.Desktop;

uses
  System.Classes, System.SysUtils, Vcl.Forms,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog,
  Blueprint.Desktop.Api in 'Blueprint.Desktop.Api.pas',
  Blueprint.Desktop.Navigation in 'Blueprint.Desktop.Navigation.pas',
  Blueprint.Desktop.Frame.Base in 'Blueprint.Desktop.Frame.Base.pas',
  Blueprint.Desktop.Grid.Adapter in 'Blueprint.Desktop.Grid.Adapter.pas',
  Blueprint.Desktop.Settings.Controller in 'Blueprint.Desktop.Settings.Controller.pas',
  Blueprint.Desktop.Customers.Controller in 'Blueprint.Desktop.Customers.Controller.pas',
  Blueprint.Desktop.Customers.Frame in 'Blueprint.Desktop.Customers.Frame.pas' {CustomersFrame},
  Blueprint.Desktop.Users.Controller in 'Blueprint.Desktop.Users.Controller.pas',
  Blueprint.Desktop.Users.Frame in 'Blueprint.Desktop.Users.Frame.pas' {UsersFrame},
  Blueprint.Desktop.Roles.Controller in 'Blueprint.Desktop.Roles.Controller.pas',
  Blueprint.Desktop.Roles.Frame in 'Blueprint.Desktop.Roles.Frame.pas' {RolesFrame},
  Blueprint.Desktop.Audit.Controller in 'Blueprint.Desktop.Audit.Controller.pas',
  Blueprint.Desktop.Audit.List in 'Blueprint.Desktop.Audit.List.pas' {AuditList},
  Blueprint.Desktop.Logs.Controller in 'Blueprint.Desktop.Logs.Controller.pas',
  Blueprint.Desktop.Logs.List in 'Blueprint.Desktop.Logs.List.pas' {LogsList},
  Blueprint.Desktop.Dashboard.Controller in 'Blueprint.Desktop.Dashboard.Controller.pas',
  Blueprint.Desktop.Dashboard.View in 'Blueprint.Desktop.Dashboard.View.pas' {DashboardView},
  Blueprint.Desktop.Settings.View in 'Blueprint.Desktop.Settings.View.pas' {SettingsView},
  Blueprint.Desktop.Login.Controller in 'Blueprint.Desktop.Login.Controller.pas',
  Blueprint.Desktop.Login in 'Blueprint.Desktop.Login.pas' {LoginForm},
  Blueprint.Desktop.Main in 'Blueprint.Desktop.Main.pas' {BlueprintMainForm};

var
  Api: TBlueprintApiClient;
  Session: TSessionInfo;

begin
  { Rhema VCL only registers its controls for the IDE. Register them here so
    the DFM streamer can instantiate them in a source-based runtime build. }
  RegisterClasses([TRhemCard, TRhemButton, TRhemStatusIndicator,
    TRhemSearchBox, TRhemPagination, TRhemFormField, TRhemDataGrid]);

  {$IFDEF DEBUG}
  // Development builds report leaked objects when the process exits.
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Delphi AI Blueprint';

  Api := TBlueprintApiClient.Create(ResolveApiBaseUrl);
  try
    if not ShowLoginDialog(Api, Session) then Exit;
    Application.CreateForm(TBlueprintMainForm, BlueprintMainForm);
    BlueprintMainForm.Configure(Api, Session);
    Application.Run;
  finally
    // The API client is owned here and borrowed by the main form, its frames
    // and controllers. Free the borrowers first: Application would otherwise
    // destroy the form during unit finalization, after the client is gone.
    FreeAndNil(BlueprintMainForm);
    Api.Free;
  end;
end.
