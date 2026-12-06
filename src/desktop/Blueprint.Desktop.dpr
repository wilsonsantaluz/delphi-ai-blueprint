program Blueprint.Desktop;

uses
  System.Classes, System.SysUtils, Vcl.Forms,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog,
  Blueprint.Desktop.Api in 'Blueprint.Desktop.Api.pas',
  Blueprint.Desktop.Navigation in 'Blueprint.Desktop.Navigation.pas',
  Blueprint.Desktop.Controllers in 'Blueprint.Desktop.Controllers.pas',
  Blueprint.Desktop.Screens in 'Blueprint.Desktop.Screens.pas',
  Blueprint.Desktop.Login.Controller in 'Blueprint.Desktop.Login.Controller.pas',
  Blueprint.Desktop.Login in 'Blueprint.Desktop.Login.pas' {LoginForm},
  Blueprint.Desktop.Main in 'Blueprint.Desktop.Main.pas' {BlueprintMainForm};

var
  Api: TBlueprintApiClient;
  Session: TSessionInfo;

begin
  { Rhema VCL only registers its controls for the IDE. Register them here so
    the DFM streamer can instantiate them in a source-based runtime build. }
  RegisterClasses([TRhemCard, TRhemButton, TRhemStatusIndicator, TRhemTabBar,
    TRhemSearchBox, TRhemPagination, TRhemFormField, TRhemDataGrid]);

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
    Api.Free;
  end;
end.
