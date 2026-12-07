unit Blueprint.Desktop.Dashboard.View;

// Dashboard screen: metric cards plus recent audit activity. Counters come
// from TDashboardController; the recent activity grid is read-only.

interface

uses
  Blueprint.Desktop.Core.MetricCard,
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Dashboard.Gateway,
  Blueprint.Desktop.Dashboard.Controller, VirtualTrees.BaseAncestorVCL,
  VirtualTrees.BaseTree, VirtualTrees.AncestorVCL, VirtualTrees.DrawTree;

type
  TDashboardView = class(TBlueprintFrame)
    PageBody: TRhemCard;
    MetricsHost: TRhemCard;
    MetricAudit: TBlueprintMetricCard;
    MetricRoles: TBlueprintMetricCard;
    MetricUsers: TBlueprintMetricCard;
    MetricCustomers: TBlueprintMetricCard;
    ActivityCard: TRhemCard;
    ActivityPager: TRhemPagination;
    ActivityGrid: TRhemDataGrid;
    procedure ActivityQueryChanged(Sender: TObject);
  protected
    procedure Resize; override;
  private
    FController: TDashboardController;
    procedure Reload;
  protected
    procedure Start; override;
  public
    class function Descriptor: TScreenDescriptor; override;
    destructor Destroy; override;
  end;

implementation

{$R *.dfm}

uses
  Blueprint.Desktop.Core.Grid;

class function TDashboardView.Descriptor: TScreenDescriptor;
begin
  Result := ScreenDescriptor('dashboard', 'Dashboard', 'dashboard', 'dashboard.read');
end;

destructor TDashboardView.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TDashboardView.Start;
begin
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TDashboardController.Create(
    TDashboardGateway.Create(Context.Connection));
  MetricCustomers.Visible := HasPermission('dashboard.read');
  MetricUsers.Visible := MetricCustomers.Visible;
  MetricRoles.Visible := MetricCustomers.Visible;
  MetricAudit.Visible := MetricCustomers.Visible;
  ActivityGrid.Pagination := ActivityPager;
  Reload;
end;

procedure TDashboardView.Reload;
var
  Counts: TDashboardCounts;
begin
  try
    Counts := FController.Counts;
    MetricCustomers.Title := IntToStr(Counts.Customers);
    MetricUsers.Title := IntToStr(Counts.Users);
    MetricRoles.Title := IntToStr(Counts.Roles);
    MetricAudit.Title := IntToStr(Counts.AuditEvents);
  except
    on E: Exception do ActivityGrid.ShowError(E.Message);
  end;

  if not HasPermission('audit.read') then
  begin
    ActivityGrid.ShowError(
      'Your account does not have the audit.read permission.');
    Exit;
  end;
  TGridBinder.Load<TActivityRow>(ActivityGrid, FController.Activity,
    'Loading recent activity...');
end;

procedure TDashboardView.Resize;
const
  Cards = 4;
var
  Gap, CardWidth: Integer;
begin
  inherited;
  if MetricCustomers = nil then Exit; // still streaming
  Gap := MetricAudit.Margins.Right;
  CardWidth := (Width - PageBody.Padding.Left - PageBody.Padding.Right -
    (Cards - 1) * Gap) div Cards;
  MetricAudit.Width := CardWidth;
  MetricRoles.Width := CardWidth;
  MetricUsers.Width := CardWidth;
  MetricCustomers.Width := CardWidth;
end;

procedure TDashboardView.ActivityQueryChanged(Sender: TObject);
begin
  Reload;
end;

end.
