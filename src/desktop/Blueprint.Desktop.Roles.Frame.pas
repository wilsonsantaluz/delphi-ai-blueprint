unit Blueprint.Desktop.Roles.Frame;

// Roles screen: passive view. Permission choices are data-driven; fixed
// controls are serialized in the DFM. Commands go through TRolesController.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.CheckLst,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog,
  Blueprint.Desktop.Api, Blueprint.Desktop.Frame.Base,
  Blueprint.Desktop.Roles.Controller;

type
  TRolesFrame = class(TBlueprintFrame)
    PageBody: TRhemCard;
    QueryHost: TPanel;
    ToolbarCard: TRhemCard;
    SearchBox: TRhemSearchBox;
    ButtonRefresh: TRhemButton;
    ButtonDelete: TRhemButton;
    ButtonEdit: TRhemButton;
    ButtonNew: TRhemButton;
    ListPager: TRhemPagination;
    ListGrid: TRhemDataGrid;
    EditorCard: TRhemCard;
    EditorScroll: TScrollBox;
    PermissionsList: TCheckListBox;
    LabelPermissions: TLabel;
    FieldDisplayName: TRhemFormField;
    EditDisplayName: TEdit;
    FieldCode: TRhemFormField;
    EditCode: TEdit;
    SaveBar: TPanel;
    ButtonSave: TRhemButton;
    ButtonCancel: TRhemButton;
    procedure NewClick(Sender: TObject);
    procedure EditClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure QueryChanged(Sender: TObject);
  private
    FController: TRolesController;
    FPermissions: TArray<string>;
    procedure LoadPermissionChoices;
    procedure ShowEditor(const AIsNew: Boolean);
    procedure Reload;
    function SelectedPermissions: TArray<string>;
  public
    destructor Destroy; override;
    procedure Bind(const AApi: TBlueprintApiClient;
      const ASession: TSessionInfo); override;
  end;

implementation

{$R *.dfm}

uses
  Blueprint.Desktop.Grid.Adapter;

destructor TRolesFrame.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TRolesFrame.Bind(const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo);
begin
  FSession := ASession;
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TRolesController.Create(AApi);

  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  TGridRows.AddColumn(ListGrid, 'Code', 'code', ckText, 180);
  TGridRows.AddColumn(ListGrid, 'Display name', 'display_name', ckText, 260);
  TGridRows.AddColumn(ListGrid, 'Permissions', 'permissions_text', ckText, 380,
    False);

  ButtonDelete.Visible := HasPermission('roles.manage');
  ButtonNew.Visible := HasPermission('roles.manage');
  ButtonEdit.Visible := ButtonNew.Visible;
  LoadPermissionChoices;
  Reload;
end;

procedure TRolesFrame.LoadPermissionChoices;
var
  Value: string;
begin
  PermissionsList.Items.Clear;
  FPermissions := nil;
  try
    FPermissions := FController.AvailablePermissions;
    for Value in FPermissions do
      PermissionsList.Items.Add(Value);
  except
    on E: Exception do
      PermissionsList.Items.Add('(cannot load permissions: ' + E.Message + ')');
  end;
end;

procedure TRolesFrame.Reload;
var
  Rows: TArray<TRoleRow>;
  Total: Integer;
  Sort: string;
begin
  ListGrid.ShowLoading('Loading roles...');
  try
    Sort := ListGrid.SortField;
    if ListGrid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
    FController.Load(ListGrid.SearchText, Sort, ListGrid.PageIndex + 1,
      ListGrid.PageSize, Rows, Total);
    TGridRows.ShowRoles(ListGrid, Rows, Total);
  except
    on E: Exception do ListGrid.ShowError(E.Message);
  end;
end;

procedure TRolesFrame.ShowEditor(const AIsNew: Boolean);
begin
  if AIsNew then
  begin
    EditCode.Text := '';
    EditDisplayName.Text := '';
  end;
  if AIsNew then EditorCard.Title := 'New role'
  else EditorCard.Title := 'Edit role';
  EditorCard.Visible := True;
  QueryHost.Visible := False;
  EditCode.SetFocus;
end;

procedure TRolesFrame.NewClick(Sender: TObject);
var
  I: Integer;
begin
  FController.BeginNew;
  for I := 0 to PermissionsList.Items.Count - 1 do
    PermissionsList.Checked[I] := False;
  ShowEditor(True);
end;

procedure TRolesFrame.EditClick(Sender: TObject);
var
  Row: TRoleRow;
  I, J: Integer;
begin
  if not TGridRows.SelectedRole(ListGrid, Row) then
  begin
    TRhemDialog.Info('Edit', 'Select a role in the grid first.');
    Exit;
  end;
  FController.BeginEdit(Row);
  EditCode.Text := Row.Code;
  EditDisplayName.Text := Row.DisplayName;
  for I := 0 to PermissionsList.Items.Count - 1 do
  begin
    PermissionsList.Checked[I] := False;
    if I > High(FPermissions) then Continue;
    for J := 0 to High(Row.Permissions) do
      if SameText(Row.Permissions[J], FPermissions[I]) then
      begin
        PermissionsList.Checked[I] := True;
        Break;
      end;
  end;
  ShowEditor(False);
end;

procedure TRolesFrame.DeleteClick(Sender: TObject);
var
  Row: TRoleRow;
begin
  if not TGridRows.SelectedRole(ListGrid, Row) then
  begin
    TRhemDialog.Info('Delete', 'Select a role in the grid first.');
    Exit;
  end;
  if not TRhemDialog.Confirm('Delete role',
    'Delete "' + Row.DisplayName + '"? This action cannot be undone.') then Exit;
  try
    FController.Remove(Row);
    Reload;
  except
    on E: Exception do Failure('Cannot delete', E.Message);
  end;
end;

procedure TRolesFrame.RefreshClick(Sender: TObject);
begin
  Reload;
end;

procedure TRolesFrame.SaveClick(Sender: TObject);
var
  Error: string;
begin
  if not FController.Validate(EditCode.Text, EditDisplayName.Text, Error) then
  begin
    Failure('Cannot save', Error);
    Exit;
  end;
  try
    FController.Save(EditCode.Text, EditDisplayName.Text, SelectedPermissions);
    FController.EndEdit;
    EditorCard.Visible := False;
    QueryHost.Visible := True;
    Reload;
  except
    on E: Exception do Failure('Cannot save', E.Message);
  end;
end;

procedure TRolesFrame.CancelClick(Sender: TObject);
begin
  FController.EndEdit;
  EditorCard.Visible := False;
  QueryHost.Visible := True;
end;

procedure TRolesFrame.QueryChanged(Sender: TObject);
begin
  Reload;
end;

function TRolesFrame.SelectedPermissions: TArray<string>;
var
  I, N: Integer;
begin
  SetLength(Result, PermissionsList.Items.Count);
  N := 0;
  for I := 0 to PermissionsList.Items.Count - 1 do
    if PermissionsList.Checked[I] and (I <= High(FPermissions)) then
    begin
      Result[N] := FPermissions[I];
      Inc(N);
    end;
  SetLength(Result, N);
end;

end.
