unit Blueprint.Desktop.Dashboard.View;

// Dashboard screen: metric cards plus recent audit activity. Counters come
// from TDashboardController; the recent activity grid is read-only.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Dashboard.Gateway,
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

procedure TDashboardView.ActivityQueryChanged(Sender: TObject);
begin
  Reload;
end;

end.
