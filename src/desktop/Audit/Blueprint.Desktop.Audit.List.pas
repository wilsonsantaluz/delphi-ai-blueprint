unit Blueprint.Desktop.Audit.List;

// Audit screen: read-only list. Columns live in the DFM; the view forwards
// queries to TAuditController and renders typed rows through the grid binder.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Audit.Gateway,
  Blueprint.Desktop.Audit.Controller,
  VirtualTrees.BaseAncestorVCL, VirtualTrees.BaseTree, VirtualTrees.AncestorVCL,
  VirtualTrees.DrawTree;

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

class function TAuditList.Descriptor: TScreenDescriptor;
begin
  Result := ScreenDescriptor('audit', 'Audit', 'list', 'audit.read');
end;

destructor TAuditList.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TAuditList.Start;
begin
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TAuditController.Create(TAuditGateway.Create(Context.Connection));
  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  Reload;
end;

procedure TAuditList.Reload;
begin
  TGridBinder.Load<TAuditEventRow>(ListGrid, FController.List, 'Loading audit events...');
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
