program Blueprint.Desktop;

uses
  Vcl.Forms,
  Blueprint.Desktop.Navigation in 'Blueprint.Desktop.Navigation.pas',
  Blueprint.Desktop.Main in 'Blueprint.Desktop.Main.pas' {BlueprintMainForm};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Delphi AI Blueprint';
  Application.CreateForm(TBlueprintMainForm, BlueprintMainForm);
  Application.Run;
end.
