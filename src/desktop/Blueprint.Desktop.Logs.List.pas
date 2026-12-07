unit Blueprint.Desktop.Logs.List;

// Logs screen: read-only list of technical log entries. TLogsController polls
// the API; the view only renders typed rows.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Api, Blueprint.Desktop.Frame.Base,
  Blueprint.Desktop.Logs.Controller;

type
  TLogsList = class(TBlueprintFrame)
    PageBody: TRhemCard;
    ToolbarCard: TRhemCard;
    SearchBox: TRhemSearchBox;
    ButtonRefresh: TRhemButton;
    ListPager: TRhemPagination;
    ListGrid: TRhemDataGrid;
    procedure RefreshClick(Sender: TObject);
    procedure QueryChanged(Sender: TObject);
  private
    FController: TLogsController;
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

destructor TLogsList.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TLogsList.Bind(const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo);
begin
  FSession := ASession;
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TLogsController.Create(AApi);

  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  TGridRows.AddColumn(ListGrid, 'Occurred at', 'occurred_at', ckDateTime, 160);
  TGridRows.AddColumn(ListGrid, 'Level', 'level', ckStatus, 100);
  TGridRows.AddColumn(ListGrid, 'Event', 'event_name', ckText, 200);
  TGridRows.AddColumn(ListGrid, 'Message', 'message', ckTwoLine, 340);
  TGridRows.AddColumn(ListGrid, 'Correlation', 'correlation_id', ckText, 220);

  Reload;
end;

procedure TLogsList.Reload;
var
  Rows: TArray<TLogRow>;
  Total: Integer;
  Sort: string;
begin
  ListGrid.ShowLoading('Loading logs...');
  try
    Sort := ListGrid.SortField;
    if ListGrid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
    FController.Load(ListGrid.SearchText, Sort, ListGrid.PageIndex + 1,
      ListGrid.PageSize, Rows, Total);
    TGridRows.ShowLogs(ListGrid, Rows, Total);
  except
    on E: Exception do ListGrid.ShowError(E.Message);
  end;
end;

procedure TLogsList.RefreshClick(Sender: TObject);
begin
  Reload;
end;

procedure TLogsList.QueryChanged(Sender: TObject);
begin
  Reload;
end;

end.
