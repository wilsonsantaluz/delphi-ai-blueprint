unit Blueprint.Desktop.Customers.Frame;

// Customers screen: passive view. Fixed controls and grid columns live in the
// DFM; the view forwards events to TCustomersController and renders typed rows
// through the generic grid binder.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Customers.Gateway,
  Blueprint.Desktop.Customers.Controller,
  VirtualTrees.BaseAncestorVCL, VirtualTrees.BaseTree, VirtualTrees.AncestorVCL,
  VirtualTrees.DrawTree;

type
  TCustomersFrame = class(TBlueprintFrame)
    PageBody: TRhemCard;
    QueryHost: TRhemCard;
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
    SaveBar: TRhemCard;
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
  protected
    procedure Start; override;
  public
    class function Descriptor: TScreenDescriptor; override;
    destructor Destroy; override;
  end;

implementation

{$R *.dfm}

uses
  Blueprint.Desktop.Core.NativeTheme,
  RhemaVCL.Theme, Blueprint.Desktop.Core.Grid;

class function TCustomersFrame.Descriptor: TScreenDescriptor;
begin
  Result := ScreenDescriptor('customers', 'Customers', 'users', 'customers.read');
end;

destructor TCustomersFrame.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TCustomersFrame.Start;
begin
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TCustomersController.Create(
    TCustomersGateway.Create(Context.Connection));
  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  ButtonDelete.Visible := HasPermission('customers.delete');
  Reload;
end;

procedure TCustomersFrame.Reload;
begin
  TGridBinder.Load<TCustomerRow>(ListGrid, FController.List, 'Loading customers...');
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
  EditorScroll.Color := TRhemTheme.Tokens.Surface;
  ThemeNative(EditorScroll);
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
  if not TGridBinder.Selected<TCustomerRow>(ListGrid, Row) then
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
  if not TGridBinder.Selected<TCustomerRow>(ListGrid, Row) then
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
