unit Blueprint.Desktop.Main;

interface

uses
  System.Classes, Vcl.Controls, Vcl.Forms,
  RhemaVCL.Controls, Blueprint.Desktop.Navigation;

type
  TBlueprintMainForm = class(TForm)
    Sidebar: TRhemCard;
    ContentCard: TRhemCard;
    MenuDashboard: TRhemButton;
    MenuCustomers: TRhemButton;
    MenuUsers: TRhemButton;
    MenuRoles: TRhemButton;
    MenuAudit: TRhemButton;
    MenuLogs: TRhemButton;
    MenuSettings: TRhemButton;
    ButtonLight: TRhemButton;
    ButtonDark: TRhemButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure NavigateClick(Sender: TObject);
    procedure LightClick(Sender: TObject);
    procedure DarkClick(Sender: TObject);
  private
    FController: TBlueprintNavigationController;
  end;

var
  BlueprintMainForm: TBlueprintMainForm;

implementation

{$R *.dfm}

uses RhemaVCL.Theme;

procedure TBlueprintMainForm.FormCreate(Sender: TObject);
begin
  FController := TBlueprintNavigationController.Create;
  TRhemTheme.Configure(tmLight, rpSageGreen);
  ContentCard.Title := FController.SelectPage(0);
  ContentCard.TitleIcon := FController.CurrentIcon;
end;

procedure TBlueprintMainForm.FormDestroy(Sender: TObject);
begin
  FController.Free;
end;

procedure TBlueprintMainForm.NavigateClick(Sender: TObject);
begin
  if (Sender is TRhemButton) and Assigned(FController) then
  begin
    ContentCard.Title := FController.SelectPage(TRhemButton(Sender).Tag);
    ContentCard.TitleIcon := FController.CurrentIcon;
  end;
end;

procedure TBlueprintMainForm.LightClick(Sender: TObject);
begin
  TRhemTheme.Configure(tmLight, rpSageGreen);
end;

procedure TBlueprintMainForm.DarkClick(Sender: TObject);
begin
  TRhemTheme.Configure(tmDark, rpSageGreen);
end;

end.
