unit Blueprint.Desktop.Customers.Frame;

// Customers screen: passive view. Fixed controls live in the DFM; the view
// forwards events to TCustomersController and renders typed rows through the
// shared grid adapter.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog,
  Blueprint.Desktop.Api, Blueprint.Desktop.Frame.Base,
  Blueprint.Desktop.Customers.Controller,
  VirtualTrees.BaseAncestorVCL, VirtualTrees.BaseTree, VirtualTrees.AncestorVCL,
  VirtualTrees.DrawTree;

type
  TCustomersFrame = class(TBlueprintFrame)
    PageBody: TRhemCard;
    QueryHost: TPanel;
    ToolbarCard: TRhemCard;
    SearchBox: TRhemSearchBox;
    ButtonRefresh: TRhemButton;
    ButtonExport: TRhemButton;
    ButtonColumns: TRhemButton;
    ButtonFilter: TRhemButton;
    ButtonDelete: TRhemButton;
    ButtonEdit: TRhemButton;
    ButtonNew: TRhemButton;
    ListPager: TRhemPagination;
    ListGrid: TRhemDataGrid;
    EditorCard: TRhemCard;
    EditorScroll: TScrollBox;
    FieldEmail: TRhemFormField;
    EditEmail: TEdit;
    FieldName: TRhemFormField;
    EditName: TEdit;
    SaveBar: TPanel;
    ButtonSave: TRhemButton;
    ButtonCancel: TRhemButton;
    procedure NewClick(Sender: TObject);
    procedure EditClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure FilterClick(Sender: TObject);
    procedure ColumnsClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure QueryChanged(Sender: TObject);
  private
    FController: TCustomersController;
    procedure ShowEditor(const AIsNew: Boolean);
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

destructor TCustomersFrame.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TCustomersFrame.Bind(const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo);
begin
  FSession := ASession;
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TCustomersController.Create(AApi);

  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  TGridRows.AddColumn(ListGrid, 'Name', 'name', ckText, 320);
  TGridRows.AddColumn(ListGrid, 'E-mail', 'email', ckText, 320);

  ButtonDelete.Visible := HasPermission('customers.delete');
  Reload;
end;

procedure TCustomersFrame.Reload;
const
  // Bounded client page. When the API holds more rows than this, the screen
  // switches to server mode and delegates search, sorting and paging to the API.
  ClientPageSize = 100;
var
  Rows: TArray<TCustomerRow>;
  Total: Integer;
  Sort: string;
begin
  ListGrid.ShowLoading('Loading customers...');
  try
    if ListGrid.DataMode = dmClient then
    begin
      FController.Load('', '', 1, ClientPageSize, Rows, Total);
      if Total > Length(Rows) then
      begin
        ListGrid.DataMode := dmServer;
        Reload;
        Exit;
      end;
    end
    else
    begin
      Sort := ListGrid.SortField;
      if ListGrid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
      FController.Load(ListGrid.SearchText, Sort, ListGrid.PageIndex + 1,
        ListGrid.PageSize, Rows, Total);
    end;
    TGridRows.ShowCustomers(ListGrid, Rows, Total);
  except
    on E: Exception do ListGrid.ShowError(E.Message);
  end;
end;

procedure TCustomersFrame.ShowEditor(const AIsNew: Boolean);
begin
  if AIsNew then
  begin
    EditName.Text := '';
    EditEmail.Text := '';
  end;
  EditorCard.Title := 'New customer';
  if not AIsNew then EditorCard.Title := 'Edit customer';
  EditorCard.Visible := True;
  QueryHost.Visible := False;
  EditName.SetFocus;
end;

procedure TCustomersFrame.NewClick(Sender: TObject);
begin
  FController.BeginNew;
  ShowEditor(True);
end;

procedure TCustomersFrame.EditClick(Sender: TObject);
var
  Row: TCustomerRow;
begin
  if not TGridRows.SelectedCustomer(ListGrid, Row) then
  begin
    TRhemDialog.Info('Edit', 'Select a customer in the grid first.');
    Exit;
  end;
  FController.BeginEdit(Row);
  EditName.Text := Row.Name;
  EditEmail.Text := Row.Email;
  ShowEditor(False);
end;

procedure TCustomersFrame.DeleteClick(Sender: TObject);
var
  Row: TCustomerRow;
begin
  if not TGridRows.SelectedCustomer(ListGrid, Row) then
  begin
    TRhemDialog.Info('Delete', 'Select a customer in the grid first.');
    Exit;
  end;
  if not TRhemDialog.Confirm('Delete customer',
    'Delete "' + Row.Name + '"? This action cannot be undone.') then Exit;
  try
    FController.Remove(Row);
    Reload;
  except
    on E: Exception do Failure('Cannot delete', E.Message);
  end;
end;

procedure TCustomersFrame.RefreshClick(Sender: TObject);
begin
  Reload;
end;

procedure TCustomersFrame.FilterClick(Sender: TObject);
begin
  // Per-column filter panel. Rhema VCL only offers it in client mode; in server
  // mode it shows a message and the API-side search is used instead.
  ListGrid.ShowFilterPanel(Sender as TControl);
end;

procedure TCustomersFrame.ColumnsClick(Sender: TObject);
begin
  ListGrid.ShowColumnChooser(Sender as TControl);
end;

procedure TCustomersFrame.ExportClick(Sender: TObject);
begin
  ListGrid.ExportWithDialog;
end;

procedure TCustomersFrame.SaveClick(Sender: TObject);
var
  Error: string;
begin
  if not FController.Validate(EditName.Text, EditEmail.Text, Error) then
  begin
    Failure('Cannot save', Error);
    Exit;
  end;
  try
    FController.Save(EditName.Text, EditEmail.Text);
    FController.EndEdit;
    EditorCard.Visible := False;
    QueryHost.Visible := True;
    Reload;
  except
    on E: Exception do Failure('Cannot save', E.Message);
  end;
end;

procedure TCustomersFrame.CancelClick(Sender: TObject);
begin
  FController.EndEdit;
  EditorCard.Visible := False;
  QueryHost.Visible := True;
end;

procedure TCustomersFrame.QueryChanged(Sender: TObject);
begin
  Reload;
end;

end.
