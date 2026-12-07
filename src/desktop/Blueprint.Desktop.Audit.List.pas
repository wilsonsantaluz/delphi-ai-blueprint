unit Blueprint.Desktop.Audit.List;

// Audit screen: read-only list of domain events. No editor and no direct
// persistence; TAuditController polls the API.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Api, Blueprint.Desktop.Frame.Base,
  Blueprint.Desktop.Audit.Controller, VirtualTrees.BaseAncestorVCL,
  VirtualTrees.BaseTree, VirtualTrees.AncestorVCL, VirtualTrees.DrawTree;

type
  TAuditList = class(TBlueprintFrame)
    PageBody: TRhemCard;
    ToolbarCard: TRhemCard;
    SearchBox: TRhemSearchBox;
    ButtonRefresh: TRhemButton;
    ListPager: TRhemPagination;
    ListGrid: TRhemDataGrid;
    procedure RefreshClick(Sender: TObject);
    procedure QueryChanged(Sender: TObject);
  private
    FController: TAuditController;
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

destructor TAuditList.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TAuditList.Bind(const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo);
begin
  FSession := ASession;
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TAuditController.Create(AApi);

  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  TGridRows.AddColumn(ListGrid, 'Occurred at', 'occurred_at', ckDateTime, 160);
  TGridRows.AddColumn(ListGrid, 'Action', 'action', ckText, 180);
  TGridRows.AddColumn(ListGrid, 'Entity', 'entity_type', ckTwoLine, 170);
  TGridRows.AddColumn(ListGrid, 'Actor', 'actor_id', ckText, 200);
  TGridRows.AddColumn(ListGrid, 'Correlation', 'correlation_id', ckText, 220);

  Reload;
end;

procedure TAuditList.Reload;
var
  Rows: TArray<TEventRow>;
  Total: Integer;
  Sort: string;
begin
  ListGrid.ShowLoading('Loading audit events...');
  try
    Sort := ListGrid.SortField;
    if ListGrid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
    FController.Load(ListGrid.SearchText, Sort, ListGrid.PageIndex + 1,
      ListGrid.PageSize, Rows, Total);
    TGridRows.ShowEvents(ListGrid, Rows, Total);
  except
    on E: Exception do ListGrid.ShowError(E.Message);
  end;
end;

procedure TAuditList.RefreshClick(Sender: TObject);
begin
  Reload;
end;

procedure TAuditList.QueryChanged(Sender: TObject);
begin
  Reload;
end;

end.
