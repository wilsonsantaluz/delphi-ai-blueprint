program Blueprint.Desktop;

uses
  System.Classes, System.SysUtils, Vcl.Forms,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog, RhemaVCL.Theme,
  Blueprint.Desktop.Styles in 'Blueprint.Desktop.Styles.pas',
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

  { Sign-in uses the light Windows Modern style when the Delphi VCL styles are
    installed; otherwise it keeps Rhema's light tokens. The signed-in shell
    reapplies the preference returned by the API for this user. }
  if ApplyBlueprintVclStyle(bvsWindowsModern) then
    TRhemTheme.Configure(tmVclStyle, rpSageGreen)
  else
    TRhemTheme.Configure(tmLight, rpSageGreen);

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
