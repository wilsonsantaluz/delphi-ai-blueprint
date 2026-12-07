unit Blueprint.Desktop.Users.Frame;

// Users screen: passive view. The role checklist is data-driven; its items are
// populated at runtime, while every fixed control is serialized in the DFM.

interface

uses
  System.Classes, System.SysUtils,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.CheckLst,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Dialog,
  Blueprint.Desktop.Core.Screens,
  Blueprint.Desktop.Users.Gateway,
  Blueprint.Desktop.Users.Controller,
  VirtualTrees.BaseAncestorVCL, VirtualTrees.BaseTree, VirtualTrees.AncestorVCL,
  VirtualTrees.DrawTree;

type
  TUsersFrame = class(TBlueprintFrame)
    PageBody: TRhemCard;
    QueryHost: TRhemCard;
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
    ActiveRow: TRhemCard;
    CheckActive: TCheckBox;
    LabelActive: TLabel;
    FieldPassword: TRhemFormField;
    EditPassword: TEdit;
    FieldDisplayName: TRhemFormField;
    EditDisplayName: TEdit;
    FieldLogin: TRhemFormField;
    EditLogin: TEdit;
    SaveBar: TRhemCard;
    ButtonSave: TRhemButton;
    ButtonCancel: TRhemButton;
    procedure NewClick(Sender: TObject);
    procedure EditClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure QueryChanged(Sender: TObject);
    procedure LabelActiveClick(Sender: TObject);
  private
    FController: TUsersController;
    FRoleIds: TArray<string>;
    procedure LoadRoleChoices;
    procedure ShowEditor(const AIsNew: Boolean);
    procedure Reload;
    function SelectedRoleIds: TArray<string>;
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

class function TUsersFrame.Descriptor: TScreenDescriptor;
begin
  Result := ScreenDescriptor('users', 'Users', 'user', 'users.manage');
end;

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

procedure TUsersFrame.Start;
begin
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TUsersController.Create(TUsersGateway.Create(Context.Connection));
  ListGrid.SearchBox := SearchBox;
  ListGrid.Pagination := ListPager;
  ButtonDelete.Visible := HasPermission('users.manage');
  ButtonNew.Visible := HasPermission('users.manage');
  ButtonEdit.Visible := ButtonNew.Visible;
  LoadRoleChoices;
  Reload;
end;

procedure TUsersFrame.LoadRoleChoices;
var
  Role: TRoleOption;
begin
  RolesList.Items.Clear;
  FRoleIds := nil;
  if not HasPermission('roles.manage') then
  begin
    RolesList.Items.Add('(role administration is not available for this account)');
    RolesList.Enabled := False;
    Exit;
  end;
  try
    for Role in FController.LoadRoles do
    begin
      FRoleIds := FRoleIds + [Role.Id];
      RolesList.Items.Add(Role.Code + ' - ' + Role.DisplayName);
    end;
  except
    on E: Exception do
      RolesList.Items.Add('(cannot load roles: ' + E.Message + ')');
  end;
end;

procedure TUsersFrame.Reload;
begin
  TGridBinder.Load<TUserRow>(ListGrid, FController.List, 'Loading users...');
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
  EditorScroll.Color := TRhemTheme.Tokens.Surface;
  ThemeNative(EditorScroll);
  RolesList.Color := TRhemTheme.Tokens.InputBackground;
  ThemeNative(RolesList);
  ThemeLabel(LabelRoles);
  ThemeLabel(LabelActive, False);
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
  Row: TUserRow;
  I: Integer;
begin
  if not TGridBinder.Selected<TUserRow>(ListGrid, Row) then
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
  Row: TUserRow;
begin
  if not TGridBinder.Selected<TUserRow>(ListGrid, Row) then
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

procedure TUsersFrame.LabelActiveClick(Sender: TObject);
begin
  CheckActive.Checked := not CheckActive.Checked;
end;

end.
