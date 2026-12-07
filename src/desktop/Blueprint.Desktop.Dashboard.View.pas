unit Blueprint.Desktop.Dashboard.View;

// Dashboard screen: metric cards plus recent audit activity. Counters come
// from TDashboardController; the recent activity grid is read-only.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Api, Blueprint.Desktop.Frame.Base,
  Blueprint.Desktop.Dashboard.Controller, VirtualTrees.BaseAncestorVCL,
  VirtualTrees.BaseTree, VirtualTrees.AncestorVCL, VirtualTrees.DrawTree;

type
  TDashboardView = class(TBlueprintFrame)
    PageBody: TRhemCard;
    MetricsHost: TPanel;
    MetricAudit: TRhemCard;
    MetricRoles: TRhemCard;
    MetricUsers: TRhemCard;
    MetricCustomers: TRhemCard;
    ActivityCard: TRhemCard;
    ActivityPager: TRhemPagination;
    ActivityGrid: TRhemDataGrid;
    procedure ActivityQueryChanged(Sender: TObject);
  private
    FController: TDashboardController;
    procedure Reload;
  public
    destructor Destroy; override;
    procedure Bind(const AApi: TBlueprintApiClient;
      const ASession: TSessionInfo); override;
  end;

implementation

{$R *.dfm}

uses
  Blueprint.Desktop.Grid.Adapter;

destructor TDashboardView.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TDashboardView.Bind(const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo);
begin
  FSession := ASession;
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TDashboardController.Create(AApi);

  MetricCustomers.Visible := HasPermission('dashboard.read');
  MetricUsers.Visible := MetricCustomers.Visible;
  MetricRoles.Visible := MetricCustomers.Visible;
  MetricAudit.Visible := MetricCustomers.Visible;

  ActivityGrid.Pagination := ActivityPager;
  TGridRows.AddColumn(ActivityGrid, 'When', 'occurred_at', ckDateTime, 150);
  TGridRows.AddColumn(ActivityGrid, 'Action', 'action', ckText, 170);
  TGridRows.AddColumn(ActivityGrid, 'Entity', 'entity_type', ckTwoLine, 180);
  TGridRows.AddColumn(ActivityGrid, 'Actor', 'actor_id', ckText, 180);
  TGridRows.AddColumn(ActivityGrid, 'Correlation', 'correlation_id', ckText, 200);

  Reload;
end;

procedure TDashboardView.Reload;
var
  Stats: TDashboardStats;
  Rows: TArray<TEventRow>;
  Total: Integer;
begin
  try
    Stats := FController.Load;
    MetricCustomers.Title := IntToStr(Stats.Customers);
    MetricUsers.Title := IntToStr(Stats.Users);
    MetricRoles.Title := IntToStr(Stats.Roles);
    MetricAudit.Title := IntToStr(Stats.AuditEvents);
  except
    on E: Exception do ActivityGrid.ShowError(E.Message);
  end;

  if not HasPermission('audit.read') then
  begin
    ActivityGrid.ShowError(
      'Your account does not have the audit.read permission.');
    Exit;
  end;

  ActivityGrid.ShowLoading('Loading recent activity...');
  try
    FController.LoadActivity(ActivityGrid.PageIndex + 1, ActivityGrid.PageSize,
      Rows, Total);
    TGridRows.ShowEvents(ActivityGrid, Rows, Total);
  except
    on E: Exception do ActivityGrid.ShowError(E.Message);
  end;
end;

procedure TDashboardView.ActivityQueryChanged(Sender: TObject);
begin
  Reload;
end;

end.
