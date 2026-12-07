unit Blueprint.Desktop.Logs.List;

// System logs screen: read-only list. Columns live in the DFM; the view forwards
// queries to TLogsController and renders typed rows through the grid binder.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Logs.Gateway,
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

class function TLogsList.Descriptor: TScreenDescriptor;
begin
  Result := ScreenDescriptor('logs', 'System logs', 'bolt', 'logs.read');
end;

destructor TLogsList.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TLogsList.Start;
begin
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TLogsController.Create(TLogsGateway.Create(Context.Connection));
  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  Reload;
end;

procedure TLogsList.Reload;
begin
  TGridBinder.Load<TSystemLogRow>(ListGrid, FController.List, 'Loading logs...');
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
