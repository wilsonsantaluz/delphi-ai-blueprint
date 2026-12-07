unit Blueprint.Desktop.Users.Frame;

// Users screen: passive view. The role checklist is data-driven; its items are
// populated at runtime, while every fixed control is serialized in the DFM.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.CheckLst,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog,
  Blueprint.Desktop.Api, Blueprint.Desktop.Frame.Base,
  Blueprint.Desktop.Users.Controller,
  VirtualTrees.BaseAncestorVCL, VirtualTrees.BaseTree, VirtualTrees.AncestorVCL,
  VirtualTrees.DrawTree;

type
  TUsersFrame = class(TBlueprintFrame)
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
    RolesList: TCheckListBox;
    LabelRoles: TLabel;
    CheckActive: TCheckBox;
    FieldPassword: TRhemFormField;
    EditPassword: TEdit;
    FieldDisplayName: TRhemFormField;
    EditDisplayName: TEdit;
    FieldLogin: TRhemFormField;
    EditLogin: TEdit;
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
    FController: TUsersController;
    FRoleIds: TArray<string>;
    FAllRoles: TArray<TRoleRow>;
    procedure LoadRoleChoices;
    procedure ShowEditor(const AIsNew: Boolean);
    procedure Reload;
    function SelectedRoleIds: TArray<string>;
  public
    destructor Destroy; override;
    procedure Bind(const AApi: TBlueprintApiClient;
      const ASession: TSessionInfo); override;
  end;

implementation

{$R *.dfm}

uses
  Blueprint.Desktop.Grid.Adapter;

function ContainsId(const AValues: TArray<string>;
  const AId: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(AValues) do
    if SameText(AValues[I], AId) then Exit(True);
  Result := False;
end;

destructor TUsersFrame.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TUsersFrame.Bind(const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo);
begin
  FSession := ASession;
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TUsersController.Create(AApi);

  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  TGridRows.AddColumn(ListGrid, 'Display name', 'display_name', ckTwoLine, 260);
  TGridRows.AddColumn(ListGrid, 'Login', 'login', ckText, 200);
  TGridRows.AddColumn(ListGrid, 'Active', 'active', ckStatus, 110);
  TGridRows.AddColumn(ListGrid, 'Roles', 'roles_text', ckText, 240, False);

  ButtonDelete.Visible := HasPermission('users.manage');
  ButtonNew.Visible := HasPermission('users.manage');
  ButtonEdit.Visible := ButtonNew.Visible;
  LoadRoleChoices;
  Reload;
end;

procedure TUsersFrame.LoadRoleChoices;
var
  I: Integer;
begin
  RolesList.Items.Clear;
  FRoleIds := nil;
  FAllRoles := nil;
  if not HasPermission('roles.manage') then
  begin
    RolesList.Items.Add('(role administration is not available for this account)');
    RolesList.Enabled := False;
    Exit;
  end;
  try
    FAllRoles := FController.AllRoles;
    SetLength(FRoleIds, Length(FAllRoles));
    for I := 0 to High(FAllRoles) do
    begin
      FRoleIds[I] := FAllRoles[I].Id;
      RolesList.Items.Add(FAllRoles[I].Code + ' - ' + FAllRoles[I].DisplayName);
    end;
  except
    on E: Exception do
      RolesList.Items.Add('(cannot load roles: ' + E.Message + ')');
  end;
end;

procedure TUsersFrame.Reload;
var
  Rows: TArray<TAccountRow>;
  Roles: TArray<TRoleRow>;
  Total: Integer;
  Sort: string;
begin
  ListGrid.ShowLoading('Loading users...');
  try
    Sort := ListGrid.SortField;
    if ListGrid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
    FController.Load(ListGrid.SearchText, Sort, ListGrid.PageIndex + 1,
      ListGrid.PageSize, Rows, Total);
    Roles := nil;
    if HasPermission('roles.manage') then
      try
        Roles := FController.AllRoles;
      except
        Roles := nil;
      end;
    TGridRows.ShowUsers(ListGrid, Rows, Roles, Total);
  except
    on E: Exception do ListGrid.ShowError(E.Message);
  end;
end;

procedure TUsersFrame.ShowEditor(const AIsNew: Boolean);
begin
  if AIsNew then
  begin
    EditLogin.Text := '';
    EditDisplayName.Text := '';
    EditPassword.Text := '';
    CheckActive.Checked := True;
  end;
  if AIsNew then EditorCard.Title := 'New user'
  else EditorCard.Title := 'Edit user';
  EditorCard.Visible := True;
  QueryHost.Visible := False;
  EditLogin.SetFocus;
end;

procedure TUsersFrame.NewClick(Sender: TObject);
var
  I: Integer;
begin
  FController.BeginNew;
  for I := 0 to RolesList.Items.Count - 1 do
    RolesList.Checked[I] := False;
  ShowEditor(True);
end;

procedure TUsersFrame.EditClick(Sender: TObject);
var
  Row: TAccountRow;
  I: Integer;
begin
  if not TGridRows.SelectedUser(ListGrid, Row) then
  begin
    TRhemDialog.Info('Edit', 'Select a user in the grid first.');
    Exit;
  end;
  FController.BeginEdit(Row);
  EditLogin.Text := Row.Login;
  EditDisplayName.Text := Row.DisplayName;
  EditPassword.Text := '';
  CheckActive.Checked := Row.Active;
  for I := 0 to RolesList.Items.Count - 1 do
    RolesList.Checked[I] := (I <= High(FRoleIds)) and
      ContainsId(Row.RoleIds, FRoleIds[I]);
  ShowEditor(False);
end;

procedure TUsersFrame.DeleteClick(Sender: TObject);
var
  Row: TAccountRow;
begin
  if not TGridRows.SelectedUser(ListGrid, Row) then
  begin
    TRhemDialog.Info('Delete', 'Select a user in the grid first.');
    Exit;
  end;
  if not TRhemDialog.Confirm('Delete user',
    'Delete "' + Row.DisplayName + '"? This action cannot be undone.') then Exit;
  try
    FController.Remove(Row);
    Reload;
  except
    on E: Exception do Failure('Cannot delete', E.Message);
  end;
end;

procedure TUsersFrame.RefreshClick(Sender: TObject);
begin
  Reload;
end;

procedure TUsersFrame.SaveClick(Sender: TObject);
var
  Error: string;
begin
  if not FController.Validate(FController.IsNew, EditLogin.Text,
    EditDisplayName.Text, EditPassword.Text, Error) then
  begin
    Failure('Cannot save', Error);
    Exit;
  end;
  try
    FController.Save(EditLogin.Text, EditDisplayName.Text, EditPassword.Text,
      CheckActive.Checked, SelectedRoleIds);
    FController.EndEdit;
    EditorCard.Visible := False;
    QueryHost.Visible := True;
    Reload;
  except
    on E: Exception do Failure('Cannot save', E.Message);
  end;
end;

procedure TUsersFrame.CancelClick(Sender: TObject);
begin
  FController.EndEdit;
  EditorCard.Visible := False;
  QueryHost.Visible := True;
end;

procedure TUsersFrame.QueryChanged(Sender: TObject);
begin
  Reload;
end;

function TUsersFrame.SelectedRoleIds: TArray<string>;
var
  I, N: Integer;
begin
  SetLength(Result, RolesList.Items.Count);
  N := 0;
  for I := 0 to RolesList.Items.Count - 1 do
    if RolesList.Checked[I] and (I <= High(FRoleIds)) then
    begin
      Result[N] := FRoleIds[I];
      Inc(N);
    end;
  SetLength(Result, N);
end;

end.
