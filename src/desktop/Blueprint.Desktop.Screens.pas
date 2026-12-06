unit Blueprint.Desktop.Screens;

// Views for the desktop shell. A screen only renders state and delegates every
// API interaction to a controller (Blueprint.Desktop.Controllers) or to the
// presentation HTTP client. No SQL, domain rule or HTTP call lives here.

interface

uses
  System.Classes, System.SysUtils, System.JSON, System.Generics.Collections,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.CheckLst,
  RhemaVCL.Controls, RhemaVCL.DataGrid, RhemaVCL.Theme, RhemaVCL.Dialog,
  Blueprint.Desktop.Api, Blueprint.Desktop.Controllers;

type
  TScreenKind = (skDashboard, skCustomers, skUsers, skRoles, skAudit, skLogs,
    skSettings);

  TBlueprintScreen = class(TPanel)
  protected
    FApi: TBlueprintApiClient;
    FSession: TSessionInfo;
    Body: TRhemCard;
    function HasPermission(const ACode: string): Boolean;
    procedure Build; virtual;
    procedure Failure(const ATitle: string; const AError: string);
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); virtual;
  end;

  TListScreen = class(TBlueprintScreen)
  protected
    QueryHost: TPanel;
    Toolbar: TPanel;
    SaveBar: TPanel;
    FieldsHost: TScrollBox;
    Grid: TRhemDataGrid;
    Search: TRhemSearchBox;
    Pager: TRhemPagination;
    Editor: TRhemCard;
    BtnNew: TRhemButton;
    BtnEdit: TRhemButton;
    BtnDelete: TRhemButton;
    BtnRefresh: TRhemButton;
    BtnSave: TRhemButton;
    BtnCancel: TRhemButton;
    FEditingId: string;
    FEditingVersion: Integer;
    FLoading: Boolean;
    procedure Build; override;
    procedure BuildEditor; virtual;
    function CanWrite: Boolean; virtual;
    function CanDelete: Boolean; virtual;
    function EditorTitle(const AIsNew: Boolean): string; virtual;
    function RowSummary(const ARow: TJSONObject): string; virtual;
    procedure LoadRows; virtual;
    procedure PopulateEditor(const ARow: TJSONObject); virtual;
    // Runs after the editor becomes visible: fields are not focusable while
    // their card is hidden.
    procedure FocusEditor; virtual;
    function PersistEditor(out AError: string): Boolean; virtual;
    procedure DeleteRow(const ARow: TJSONObject); virtual;
    procedure Reload;
    procedure BeginEdit(const ARow: TJSONObject);
    procedure EndEdit;
    procedure NewClick(Sender: TObject);
    procedure EditClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure QueryChanged(Sender: TObject);
    procedure RowActivated(Sender: TObject; ARow: TJSONObject);
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
  end;

  TDashboardScreen = class(TBlueprintScreen)
  private
    FController: TDashboardController;
    FEvents: TEventController;
    FActivity: TRhemDataGrid;
    FMetrics: array[0..3] of TRhemCard;
    procedure LoadActivity;
    procedure ActivityQueryChanged(Sender: TObject);
  protected
    procedure Build; override;
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
  end;

  TCustomersScreen = class(TListScreen)
  private
    FController: TCustomerController;
    EditName: TEdit;
    EditEmail: TEdit;
    FieldName: TRhemFormField;
    FieldEmail: TRhemFormField;
  protected
    procedure Build; override;
    procedure BuildEditor; override;
    function CanDelete: Boolean; override;
    function EditorTitle(const AIsNew: Boolean): string; override;
    function RowSummary(const ARow: TJSONObject): string; override;
    procedure LoadRows; override;
    procedure PopulateEditor(const ARow: TJSONObject); override;
    procedure FocusEditor; override;
    function PersistEditor(out AError: string): Boolean; override;
    procedure DeleteRow(const ARow: TJSONObject); override;
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
  end;

  TUsersScreen = class(TListScreen)
  private
    FController: TUserController;
    FRoles: TRoleController;
    EditLogin: TEdit;
    EditDisplayName: TEdit;
    EditPassword: TEdit;
    CheckActive: TCheckBox;
    RolesList: TCheckListBox;
    RoleIds: TArray<string>;
    FieldLogin: TRhemFormField;
    FieldDisplayName: TRhemFormField;
    FieldPassword: TRhemFormField;
    procedure LoadRoleChoices;
    function SelectedRoleIds: TArray<string>;
  protected
    procedure Build; override;
    procedure BuildEditor; override;
    function EditorTitle(const AIsNew: Boolean): string; override;
    function RowSummary(const ARow: TJSONObject): string; override;
    procedure LoadRows; override;
    procedure PopulateEditor(const ARow: TJSONObject); override;
    procedure FocusEditor; override;
    function PersistEditor(out AError: string): Boolean; override;
    procedure DeleteRow(const ARow: TJSONObject); override;
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
  end;

  TRolesScreen = class(TListScreen)
  private
    FController: TRoleController;
    EditCode: TEdit;
    EditDisplayName: TEdit;
    PermissionsList: TCheckListBox;
    FieldCode: TRhemFormField;
    FieldDisplayName: TRhemFormField;
    procedure LoadPermissionChoices;
    function SelectedPermissions: TArray<string>;
  protected
    procedure Build; override;
    procedure BuildEditor; override;
    function EditorTitle(const AIsNew: Boolean): string; override;
    function RowSummary(const ARow: TJSONObject): string; override;
    procedure LoadRows; override;
    procedure PopulateEditor(const ARow: TJSONObject); override;
    procedure FocusEditor; override;
    function PersistEditor(out AError: string): Boolean; override;
    procedure DeleteRow(const ARow: TJSONObject); override;
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
  end;

  TAuditScreen = class(TListScreen)
  private
    FController: TEventController;
  protected
    procedure Build; override;
    function CanWrite: Boolean; override;
    function CanDelete: Boolean; override;
    procedure LoadRows; override;
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
  end;

  TLogsScreen = class(TListScreen)
  private
    FController: TEventController;
  protected
    procedure Build; override;
    function CanWrite: Boolean; override;
    function CanDelete: Boolean; override;
    procedure LoadRows; override;
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
  end;

  TSettingsScreen = class(TBlueprintScreen)
  private
    FController: TSettingsController;
    BtnLight: TRhemButton;
    BtnDark: TRhemButton;
    PaletteBox: TComboBox;
    BtnSave: TRhemButton;
    Status: TRhemStatusIndicator;
    FOnPreferencesSaved: TNotifyEvent;
    function ModeCode: string;
    function PaletteCode: string;
    procedure LightClick(Sender: TObject);
    procedure DarkClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
  protected
    procedure Build; override;
  public
    constructor CreateScreen(AOwner: TComponent;
      const AApi: TBlueprintApiClient; const ASession: TSessionInfo); override;
    property OnPreferencesSaved: TNotifyEvent read FOnPreferencesSaved
      write FOnPreferencesSaved;
  end;

function CreateScreen(const AKind: TScreenKind; AOwner: TComponent;
  const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo): TBlueprintScreen;

implementation

const
  PaletteCodes: array[0..6] of string =
    ('sage-green', 'rhema-teal', 'ocean-blue', 'graphite', 'burgundy',
     'windows-modern', 'glow');
  PaletteNames: array[0..6] of string =
    ('Sage green', 'Rhema teal', 'Ocean blue', 'Graphite', 'Burgundy',
     'Windows Modern (VCL style)', 'Glow (VCL dark style)');

function PaletteDisplayName(const ACode: string): string;
var I: Integer;
begin
  for I := Low(PaletteCodes) to High(PaletteCodes) do
    if SameText(PaletteCodes[I], ACode) then Exit(PaletteNames[I]);
  Result := '';
end;

function RowText(const ARow: TJSONObject; const AName: string): string;
var Value: TJSONValue;
begin
  Result := '';
  if ARow = nil then Exit;
  Value := ARow.GetValue(AName);
  if (Value <> nil) and not (Value is TJSONNull) then Result := Value.Value;
end;

function RowInt(const ARow: TJSONObject; const AName: string;
  const ADefault: Integer): Integer;
var Value: TJSONValue;
begin
  Result := ADefault;
  if ARow = nil then Exit;
  Value := ARow.GetValue(AName);
  if Value is TJSONNumber then Result := TJSONNumber(Value).AsInt
  else if (Value <> nil) and not (Value is TJSONNull) then
    Result := StrToIntDef(Value.Value, ADefault);
end;

function RowBool(const ARow: TJSONObject; const AName: string;
  const ADefault: Boolean): Boolean;
var Value: TJSONValue;
begin
  Value := nil;
  if ARow <> nil then Value := ARow.GetValue(AName);
  if Value is TJSONBool then Result := TJSONBool(Value).AsBoolean
  else Result := ADefault;
end;

function RowTextArray(const ARow: TJSONObject; const AName: string): TArray<string>;
var Value: TJSONValue; Items: TJSONArray; List: TList<string>; I: Integer;
begin
  List := TList<string>.Create;
  try
    if (ARow <> nil) and (AName <> '') then
    begin
      Value := ARow.GetValue(AName);
      if Value is TJSONArray then
      begin
        Items := TJSONArray(Value);
        for I := 0 to Items.Count - 1 do
          if not (Items.Items[I] is TJSONNull) then
            List.Add(Items.Items[I].Value);
      end;
    end;
    Result := List.ToArray;
  finally
    List.Free;
  end;
end;

function ContainsText(const AValues: TArray<string>;
  const AValue: string): Boolean;
var I: Integer;
begin
  for I := 0 to High(AValues) do
    if SameText(AValues[I], AValue) then Exit(True);
  Result := False;
end;

function AddColumn(const AGrid: TRhemDataGrid; const ACaption,
  AField: string; const AKind: TRhemColumnKind;
  const AWidth: Integer; const ASortable: Boolean = True): TRhemGridColumn;
begin
  Result := AGrid.Header.Columns.Add as TRhemGridColumn;
  Result.Text := ACaption;
  Result.FieldName := AField;
  Result.Kind := AKind;
  Result.Width := AWidth;
  // Computed columns have no database field for the API to sort by.
  Result.Sortable := ASortable;
end;

function MakeButton(AOwner: TComponent; AParent: TWinControl;
  const ACaption, AIcon: string; const AKind: TRhemButtonKind;
  const AOnClick: TNotifyEvent; const AWidth: Integer): TRhemButton;
begin
  Result := TRhemButton.Create(AOwner);
  Result.Parent := AParent;
  Result.Align := alRight;
  Result.AlignWithMargins := True;
  Result.Margins.SetBounds(8, 0, 0, 0);
  Result.Caption := ACaption;
  Result.IconName := AIcon;
  Result.Kind := AKind;
  Result.Width := AWidth;
  Result.OnClick := AOnClick;
end;

function AddField(AOwner: TComponent; AParent: TWinControl; const ACaption: string;
  const ADescription: string; out AField: TRhemFormField;
  out AEdit: TEdit): TRhemFormField;
begin
  AField := TRhemFormField.Create(AOwner);
  AField.Parent := AParent;
  AField.Align := alTop;
  AField.AlignWithMargins := True;
  AField.Margins.SetBounds(0, 0, 0, 12);
  AField.Caption := ACaption;
  AField.Description := ADescription;
  AEdit := TEdit.Create(AOwner);
  AEdit.Parent := AField;
  Result := AField;
end;

{ TBlueprintScreen }

constructor TBlueprintScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited Create(AOwner);
  // AOwner only establishes ownership; a screen must also join the visual
  // tree, otherwise it is built but never shown.
  if AOwner is TWinControl then
    Parent := TWinControl(AOwner);
  FApi := AApi;
  FSession := ASession;
  Align := alClient;
  BevelOuter := bvNone;
  ShowCaption := False;
  Name := 'BlueprintScreen';
  Build;
end;

function TBlueprintScreen.HasPermission(const ACode: string): Boolean;
begin
  Result := ContainsText(FSession.Permissions, ACode);
end;

procedure TBlueprintScreen.Failure(const ATitle: string; const AError: string);
begin
  TRhemDialog.Error(ATitle, AError);
end;

procedure TBlueprintScreen.Build;
begin
  Body := TRhemCard.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.Variant := cvPage;
  Body.AutoSize := False;
  Body.Padding.SetBounds(16, 12, 16, 12);
end;

{ TListScreen }

constructor TListScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
  Reload;
end;

procedure TListScreen.Build;
begin
  inherited Build;

  QueryHost := TPanel.Create(Self);
  QueryHost.Parent := Body;
  QueryHost.Align := alClient;
  QueryHost.BevelOuter := bvNone;
  QueryHost.ShowCaption := False;
  QueryHost.ParentBackground := False;
  QueryHost.StyleElements := [];
  QueryHost.Color := Body.SurfaceColor;

  Editor := TRhemCard.Create(Self);
  Editor.Parent := Body;
  Editor.Align := alClient;
  Editor.Variant := cvCard;
  Editor.AutoSize := False;
  Editor.Title := 'Editor';
  Editor.Description := 'Fields marked with * are required.';
  Editor.Visible := False;

  Toolbar := TPanel.Create(Self);
  Toolbar.Parent := QueryHost;
  Toolbar.Align := alTop;
  Toolbar.Height := 50;
  Toolbar.BevelOuter := bvNone;
  Toolbar.ShowCaption := False;
  Toolbar.ParentBackground := False;
  Toolbar.StyleElements := [];
  Toolbar.Color := QueryHost.Color;
  Toolbar.Padding.SetBounds(0, 0, 0, 8);

  Pager := TRhemPagination.Create(Self);
  Pager.Parent := QueryHost;
  Pager.Align := alBottom;
  Pager.Height := 44;
  Pager.PageSize := 25;

  Search := TRhemSearchBox.Create(Self);
  Search.Parent := Toolbar;
  Search.Align := alLeft;
  Search.Width := 300;
  Search.TextHint := 'Search...';
  Search.OnSearch := QueryChanged;

  Grid := TRhemDataGrid.Create(Self);
  Grid.Parent := QueryHost;
  Grid.Align := alClient;
  Grid.KeyField := 'id';
  Grid.DataMode := dmServer;
  Grid.SearchBox := Search;
  Grid.Pagination := Pager;
  Grid.EmptyTitle := 'No records';
  Grid.EmptyDescription := 'Adjust the search or add a new record.';
  Grid.OnQueryChanged := QueryChanged;
  Grid.OnRowActivate := RowActivated;

  BtnRefresh := MakeButton(Self, Toolbar, 'Refresh', 'refresh', bkGhost,
    RefreshClick, 108);
  BtnDelete := MakeButton(Self, Toolbar, 'Delete', 'trash', bkDangerGhost,
    DeleteClick, 104);
  BtnEdit := MakeButton(Self, Toolbar, 'Edit', 'edit', bkSecondary, EditClick, 92);
  BtnNew := MakeButton(Self, Toolbar, 'New', 'plus', bkPrimary, NewClick, 92);

  BtnNew.Visible := CanWrite;
  BtnEdit.Visible := CanWrite;
  BtnDelete.Visible := CanDelete;

  SaveBar := TPanel.Create(Self);
  SaveBar.Parent := Editor;
  SaveBar.Align := alBottom;
  SaveBar.Height := 56;
  SaveBar.BevelOuter := bvNone;
  SaveBar.ShowCaption := False;
  SaveBar.ParentBackground := False;
  SaveBar.StyleElements := [];
  SaveBar.Color := Body.SurfaceColor;
  SaveBar.Padding.SetBounds(12, 8, 12, 8);

  BtnSave := MakeButton(Self, SaveBar, 'Save', 'save', bkPrimary, SaveClick, 108);
  BtnCancel := MakeButton(Self, SaveBar, 'Cancel', 'x', bkSecondary, CancelClick,
    108);

  FieldsHost := TScrollBox.Create(Self);
  FieldsHost.Parent := Editor;
  FieldsHost.Align := alClient;
  FieldsHost.BorderStyle := bsNone;
  FieldsHost.Padding.SetBounds(12, 8, 12, 8);
  FieldsHost.Color := Body.SurfaceColor;
  FieldsHost.ParentBackground := False;
  FieldsHost.StyleElements := [];

  BuildEditor;
end;

procedure TListScreen.BuildEditor;
begin
end;

function TListScreen.CanWrite: Boolean;
begin
  Result := True;
end;

function TListScreen.CanDelete: Boolean;
begin
  Result := True;
end;

function TListScreen.EditorTitle(const AIsNew: Boolean): string;
begin
  if AIsNew then Result := 'New record' else Result := 'Edit record';
end;

function TListScreen.RowSummary(const ARow: TJSONObject): string;
begin
  Result := RowText(ARow, 'name');
end;

procedure TListScreen.LoadRows;
begin
end;

procedure TListScreen.FocusEditor;
begin
  if BtnSave.CanFocus then
    BtnSave.SetFocus;
end;

procedure TListScreen.PopulateEditor(const ARow: TJSONObject);
begin
end;

function TListScreen.PersistEditor(out AError: string): Boolean;
begin
  AError := 'This screen does not save records.';
  Result := False;
end;

procedure TListScreen.DeleteRow(const ARow: TJSONObject);
begin
end;

procedure TListScreen.Reload;
begin
  if FLoading or (Grid = nil) then Exit;
  FLoading := True;
  Grid.ShowLoading('Loading records...');
  try
    try
      LoadRows;
    except
      on E: Exception do Grid.ShowError(E.Message);
    end;
  finally
    FLoading := False;
  end;
end;

procedure TListScreen.BeginEdit(const ARow: TJSONObject);
begin
  if not CanWrite then Exit;
  FEditingId := RowText(ARow, 'id');
  FEditingVersion := RowInt(ARow, 'version', 0);
  PopulateEditor(ARow);
  Editor.Title := EditorTitle(FEditingId = '');
  Editor.Visible := True;
  QueryHost.Visible := False;
  FocusEditor;
end;

procedure TListScreen.EndEdit;
begin
  Editor.Visible := False;
  QueryHost.Visible := True;
  FEditingId := '';
  FEditingVersion := 0;
end;

procedure TListScreen.NewClick(Sender: TObject);
begin
  BeginEdit(nil);
end;

procedure TListScreen.EditClick(Sender: TObject);
var Row: TJSONObject;
begin
  Row := Grid.FocusedRow;
  if Row = nil then
    TRhemDialog.Info('Edit', 'Select a record in the grid first.')
  else
    BeginEdit(Row);
end;

procedure TListScreen.RowActivated(Sender: TObject; ARow: TJSONObject);
begin
  if CanWrite and (ARow <> nil) then BeginEdit(ARow);
end;

procedure TListScreen.DeleteClick(Sender: TObject);
var Row: TJSONObject;
begin
  if not CanDelete then Exit;
  Row := Grid.FocusedRow;
  if Row = nil then
  begin
    TRhemDialog.Info('Delete', 'Select a record in the grid first.');
    Exit;
  end;
  if not TRhemDialog.Confirm('Delete record',
    'Delete "' + RowSummary(Row) + '"? This action cannot be undone.') then Exit;
  try
    DeleteRow(Row);
    Reload;
  except
    on E: Exception do Failure('Cannot delete', E.Message);
  end;
end;

procedure TListScreen.RefreshClick(Sender: TObject);
begin
  Reload;
end;

procedure TListScreen.SaveClick(Sender: TObject);
var Error: string; Saved: Boolean;
begin
  Error := '';
  try
    Saved := PersistEditor(Error);
  except
    on E: Exception do
    begin
      Saved := False;
      Error := E.Message;
    end;
  end;
  if Saved then
  begin
    EndEdit;
    Reload;
  end
  else if Error <> '' then
    Failure('Cannot save', Error);
end;

procedure TListScreen.CancelClick(Sender: TObject);
begin
  EndEdit;
end;

procedure TListScreen.QueryChanged(Sender: TObject);
begin
  Reload;
end;

{ TDashboardScreen }

constructor TDashboardScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
  LoadActivity;
end;

procedure TDashboardScreen.Build;
var Row: TPanel; GridCard: TRhemCard;
  function NewMetric(const AIndex: Integer; const ACaption, AIcon: string): TRhemCard;
  begin
    Result := TRhemCard.Create(Self);
    Result.Parent := Row;
    Result.Align := alLeft;
    Result.AutoSize := False;
    Result.Variant := cvElevated;
    Result.TitleStyle := tsMetric;
    Result.Title := '0';
    Result.Description := ACaption;
    Result.TitleIcon := AIcon;
    Result.Width := 200;
    Result.AlignWithMargins := True;
    Result.Margins.SetBounds(0, 0, 12, 0);
    Result.Visible := HasPermission('dashboard.read');
    FMetrics[AIndex] := Result;
  end;
begin
  inherited Build;
  FController := TDashboardController.Create(FApi);
  FEvents := TEventController.Create(FApi);

  Row := TPanel.Create(Self);
  Row.Parent := Body;
  Row.Align := alTop;
  Row.Height := 104;
  Row.BevelOuter := bvNone;
  Row.ShowCaption := False;
  Row.ParentBackground := False;
  Row.StyleElements := [];
  Row.Color := Body.SurfaceColor;

  NewMetric(0, 'Customers', 'users');
  NewMetric(1, 'Users', 'user');
  NewMetric(2, 'Roles', 'shield');
  NewMetric(3, 'Audit events', 'list');

  GridCard := TRhemCard.Create(Self);
  GridCard.Parent := Body;
  GridCard.Align := alClient;
  GridCard.Variant := cvCard;
  GridCard.AutoSize := False;
  GridCard.Title := 'Recent activity';
  GridCard.Description := 'Latest audit events produced by the API.';
  GridCard.AlignWithMargins := True;
  GridCard.Margins.SetBounds(0, 16, 0, 0);
  GridCard.Padding.SetBounds(1, 8, 1, 1);

  FActivity := TRhemDataGrid.Create(Self);
  FActivity.Parent := GridCard;
  FActivity.Align := alClient;
  FActivity.KeyField := 'id';
  FActivity.DataMode := dmServer;
  FActivity.EmptyTitle := 'No audit events yet';
  FActivity.EmptyDescription := 'Change a record to populate the audit trail.';
  AddColumn(FActivity, 'When', 'occurred_at', ckDateTime, 150);
  AddColumn(FActivity, 'Action', 'action', ckText, 170);
  AddColumn(FActivity, 'Entity', 'entity_type', ckTwoLine, 180);
  AddColumn(FActivity, 'Actor', 'actor_id', ckText, 180);
  AddColumn(FActivity, 'Correlation', 'correlation_id', ckText, 200);
  FActivity.OnQueryChanged := ActivityQueryChanged;
end;

procedure TDashboardScreen.ActivityQueryChanged(Sender: TObject);
begin
  LoadActivity;
end;

procedure TDashboardScreen.LoadActivity;
var Stats: TDashboardStats; Rows: TArray<TEventRow>; Total, I: Integer;
  Data: TJSONArray; Row: TJSONObject;
begin
  try
    Stats := FController.Load;
    FMetrics[0].Title := IntToStr(Stats.Customers);
    FMetrics[1].Title := IntToStr(Stats.Users);
    FMetrics[2].Title := IntToStr(Stats.Roles);
    FMetrics[3].Title := IntToStr(Stats.AuditEvents);
  except
    on E: Exception do
      if FActivity <> nil then FActivity.ShowError(E.Message);
  end;
  if FActivity = nil then Exit;
  if not HasPermission('audit.read') then
  begin
    FActivity.ShowError('Your account does not have the audit.read permission.');
    Exit;
  end;
  try
    FEvents.LoadAudit('', '-occurred_at', FActivity.PageIndex + 1,
      FActivity.PageSize, Rows, Total);
    Data := TJSONArray.Create;
    try
      for I := 0 to High(Rows) do
      begin
        Row := TJSONObject.Create;
        Row.AddPair('id', Rows[I].Id);
        Row.AddPair('occurred_at', Rows[I].OccurredAt);
        Row.AddPair('action', Rows[I].Action);
        Row.AddPair('entity_type', Rows[I].EntityType + ' ' + Rows[I].EntityId);
        Row.AddPair('actor_id', Rows[I].ActorId);
        Row.AddPair('correlation_id', Rows[I].CorrelationId);
        Data.AddElement(Row);
      end;
      FActivity.SetRows(Data, Total);
    finally
      Data.Free;
    end;
  except
    on E: Exception do FActivity.ShowError(E.Message);
  end;
end;

{ TCustomersScreen }

constructor TCustomersScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
end;

procedure TCustomersScreen.Build;
begin
  inherited Build;
  FController := TCustomerController.Create(FApi);
  Search.TextHint := 'Search customers by name...';
  Editor.Description := 'Name and e-mail are stored by the Horse API.';
  AddColumn(Grid, 'Name', 'name', ckText, 320);
  AddColumn(Grid, 'E-mail', 'email', ckText, 320);
end;

procedure TCustomersScreen.BuildEditor;
begin
  AddField(Self, FieldsHost, 'Name', '', FieldName, EditName);
  FieldName.Required := True;
  AddField(Self, FieldsHost, 'E-mail', 'Used for contact only.', FieldEmail,
    EditEmail);
end;

function TCustomersScreen.CanDelete: Boolean;
begin
  Result := HasPermission('customers.delete');
end;

function TCustomersScreen.EditorTitle(const AIsNew: Boolean): string;
begin
  if AIsNew then Result := 'New customer' else Result := 'Edit customer';
end;

function TCustomersScreen.RowSummary(const ARow: TJSONObject): string;
begin
  Result := RowText(ARow, 'name');
end;

procedure TCustomersScreen.LoadRows;
var Rows: TArray<TCustomerRow>; Total, I: Integer; Data: TJSONArray;
  Row: TJSONObject; Sort: string;
begin
  Sort := Grid.SortField;
  if Grid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
  FController.Load(Grid.SearchText, Sort, Grid.PageIndex + 1,
    Grid.PageSize, Rows, Total);
  Data := TJSONArray.Create;
  try
    for I := 0 to High(Rows) do
    begin
      Row := TJSONObject.Create;
      Row.AddPair('id', Rows[I].Id);
      Row.AddPair('name', Rows[I].Name);
      Row.AddPair('email', Rows[I].Email);
      Row.AddPair('version', TJSONNumber.Create(Rows[I].Version));
      Data.AddElement(Row);
    end;
    Grid.SetRows(Data, Total);
  finally
    Data.Free;
  end;
end;

procedure TCustomersScreen.PopulateEditor(const ARow: TJSONObject);
begin
  EditName.Text := RowText(ARow, 'name');
  EditEmail.Text := RowText(ARow, 'email');
end;

procedure TCustomersScreen.FocusEditor;
begin
  if EditName.CanFocus then
    EditName.SetFocus;
end;

function TCustomersScreen.PersistEditor(out AError: string): Boolean;
begin
  Result := False;
  if not FController.Validate(EditName.Text, EditEmail.Text, AError) then Exit;
  FController.Save(FEditingId, EditName.Text, EditEmail.Text, FEditingVersion);
  Result := True;
end;

procedure TCustomersScreen.DeleteRow(const ARow: TJSONObject);
begin
  FController.Remove(RowText(ARow, 'id'), RowInt(ARow, 'version', 0));
end;

{ TUsersScreen }

constructor TUsersScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
end;

procedure TUsersScreen.Build;
begin
  inherited Build;
  FController := TUserController.Create(FApi);
  FRoles := TRoleController.Create(FApi);
  Search.TextHint := 'Search users by display name...';
  Editor.Description := 'Leave the password blank to keep the current one.';
  AddColumn(Grid, 'Display name', 'display_name', ckTwoLine, 260);
  AddColumn(Grid, 'Login', 'login', ckText, 200);
  AddColumn(Grid, 'Active', 'active', ckStatus, 110);
  AddColumn(Grid, 'Roles', 'roles_text', ckText, 240, False);
  LoadRoleChoices;
end;

procedure TUsersScreen.LoadRoleChoices;
var Roles: TArray<TRoleRow>; I: Integer;
begin
  RolesList.Items.Clear;
  RoleIds := nil;
  if not HasPermission('roles.manage') then
  begin
    RolesList.Items.Add('(role administration is not available for this account)');
    RolesList.Enabled := False;
    Exit;
  end;
  try
    Roles := FRoles.AllRoles;
    SetLength(RoleIds, Length(Roles));
    for I := 0 to High(Roles) do
    begin
      RoleIds[I] := Roles[I].Id;
      RolesList.Items.Add(Roles[I].Code + ' - ' + Roles[I].DisplayName);
    end;
  except
    on E: Exception do
      RolesList.Items.Add('(cannot load roles: ' + E.Message + ')');
  end;
end;

procedure TUsersScreen.BuildEditor;
var
  LabelRoles: TLabel;
  RoleSection: TPanel;
begin
  AddField(Self, FieldsHost, 'Login', '', FieldLogin, EditLogin);
  FieldLogin.Required := True;
  AddField(Self, FieldsHost, 'Display name', '', FieldDisplayName, EditDisplayName);
  FieldDisplayName.Required := True;
  AddField(Self, FieldsHost, 'Password',
    'At least 12 characters; blank keeps the current password.', FieldPassword,
    EditPassword);
  EditPassword.PasswordChar := '*';

  // Account state and role membership live in their own bottom section so the
  // top-aligned field stack is not disturbed by margin-based ordering.
  RoleSection := TPanel.Create(Self);
  RoleSection.Parent := FieldsHost;
  RoleSection.Align := alBottom;
  RoleSection.Height := 210;
  RoleSection.BevelOuter := bvNone;
  RoleSection.ShowCaption := False;
  RoleSection.ParentBackground := False;
  RoleSection.StyleElements := [];
  RoleSection.Color := Body.SurfaceColor;

  CheckActive := TCheckBox.Create(Self);
  CheckActive.Parent := RoleSection;
  CheckActive.Align := alTop;
  CheckActive.Caption := 'Active account';
  CheckActive.Checked := True;
  CheckActive.AlignWithMargins := True;
  CheckActive.Margins.SetBounds(0, 4, 0, 12);

  LabelRoles := TLabel.Create(Self);
  LabelRoles.Parent := RoleSection;
  LabelRoles.Align := alTop;
  LabelRoles.Caption := 'Roles';
  LabelRoles.AlignWithMargins := True;
  LabelRoles.Margins.SetBounds(0, 0, 0, 4);
  // Disable the VCL style hook so the caption blends with the dark card.
  LabelRoles.StyleElements := [];
  LabelRoles.Transparent := False;
  LabelRoles.Color := RoleSection.Color;

  RolesList := TCheckListBox.Create(Self);
  RolesList.Parent := RoleSection;
  RolesList.Align := alClient;
  RolesList.AlignWithMargins := True;
  RolesList.Margins.SetBounds(0, 0, 0, 8);
end;

function TUsersScreen.EditorTitle(const AIsNew: Boolean): string;
begin
  if AIsNew then Result := 'New user' else Result := 'Edit user';
end;

function TUsersScreen.RowSummary(const ARow: TJSONObject): string;
begin
  Result := RowText(ARow, 'display_name');
end;

function TUsersScreen.SelectedRoleIds: TArray<string>;
var I, N: Integer;
begin
  SetLength(Result, RolesList.Items.Count);
  N := 0;
  for I := 0 to RolesList.Items.Count - 1 do
    if RolesList.Checked[I] and (I <= High(RoleIds)) then
    begin
      Result[N] := RoleIds[I];
      Inc(N);
    end;
  SetLength(Result, N);
end;

procedure TUsersScreen.LoadRows;
var Rows: TArray<TAccountRow>; AllRoles: TArray<TRoleRow>; Total, I, J: Integer; Data: TJSONArray;
  Row: TJSONObject; Sort, RoleText: string; Ids: TJSONArray;
begin
  Sort := Grid.SortField;
  if Grid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
  FController.Load(Grid.SearchText, Sort, Grid.PageIndex + 1,
    Grid.PageSize, Rows, Total);
  AllRoles := nil;
  if HasPermission('roles.manage') then
    try
      AllRoles := FRoles.AllRoles;
    except
      AllRoles := nil;
    end;
  Data := TJSONArray.Create;
  try
    for I := 0 to High(Rows) do
    begin
      RoleText := '';
      for J := 0 to High(AllRoles) do
        if ContainsText(Rows[I].RoleIds, AllRoles[J].Id) then
        begin
          if RoleText <> '' then RoleText := RoleText + ', ';
          RoleText := RoleText + AllRoles[J].Code;
        end;
      Ids := TJSONArray.Create;
      for J := 0 to High(Rows[I].RoleIds) do Ids.Add(Rows[I].RoleIds[J]);
      Row := TJSONObject.Create;
      Row.AddPair('id', Rows[I].Id);
      Row.AddPair('login', Rows[I].Login);
      Row.AddPair('display_name', Rows[I].DisplayName);
      Row.AddPair('active', TJSONBool.Create(Rows[I].Active));
      Row.AddPair('version', TJSONNumber.Create(Rows[I].Version));
      Row.AddPair('role_ids', Ids);
      Row.AddPair('roles_text', RoleText);
      Data.AddElement(Row);
    end;
    Grid.SetRows(Data, Total);
  finally
    Data.Free;
  end;
end;

procedure TUsersScreen.PopulateEditor(const ARow: TJSONObject);
var Ids: TArray<string>; I: Integer;
begin
  EditLogin.Text := RowText(ARow, 'login');
  EditDisplayName.Text := RowText(ARow, 'display_name');
  EditPassword.Text := '';
  CheckActive.Checked := RowBool(ARow, 'active', True);
  Ids := RowTextArray(ARow, 'role_ids');
  for I := 0 to RolesList.Items.Count - 1 do
    RolesList.Checked[I] := (I <= High(RoleIds)) and ContainsText(Ids, RoleIds[I]);
end;

procedure TUsersScreen.FocusEditor;
begin
  if EditLogin.CanFocus then
    EditLogin.SetFocus;
end;

function TUsersScreen.PersistEditor(out AError: string): Boolean;
begin
  Result := False;
  if not FController.Validate(FEditingId = '', EditLogin.Text,
    EditDisplayName.Text, EditPassword.Text, AError) then Exit;
  FController.Save(FEditingId, EditLogin.Text, EditDisplayName.Text,
    EditPassword.Text, CheckActive.Checked, SelectedRoleIds, FEditingVersion);
  Result := True;
end;

procedure TUsersScreen.DeleteRow(const ARow: TJSONObject);
begin
  FController.Remove(RowText(ARow, 'id'), RowInt(ARow, 'version', 0));
end;

{ TRolesScreen }

constructor TRolesScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
end;

procedure TRolesScreen.Build;
begin
  inherited Build;
  FController := TRoleController.Create(FApi);
  Search.TextHint := 'Search roles by display name...';
  Editor.Description := 'Permissions are checked by the API on every request.';
  AddColumn(Grid, 'Code', 'code', ckText, 180);
  AddColumn(Grid, 'Display name', 'display_name', ckText, 260);
  AddColumn(Grid, 'Permissions', 'permissions_text', ckTwoLine, 380, False);
  // BuildEditor runs inside inherited Build, before FController exists.
  LoadPermissionChoices;
end;

procedure TRolesScreen.LoadPermissionChoices;
var Codes: TArray<string>; I: Integer;
begin
  PermissionsList.Items.Clear;
  try
    Codes := FController.AvailablePermissions;
    for I := 0 to High(Codes) do PermissionsList.Items.Add(Codes[I]);
  except
    on E: Exception do
      PermissionsList.Items.Add('(cannot load permissions: ' + E.Message + ')');
  end;
end;

procedure TRolesScreen.BuildEditor;
var
  LabelPermissions: TLabel;
  PermissionSection: TPanel;
begin
  AddField(Self, FieldsHost, 'Code', 'Lowercase identifier, e.g. support-agent.',
    FieldCode, EditCode);
  FieldCode.Required := True;
  AddField(Self, FieldsHost, 'Display name', '', FieldDisplayName,
    EditDisplayName);
  FieldDisplayName.Required := True;

  PermissionSection := TPanel.Create(Self);
  PermissionSection.Parent := FieldsHost;
  PermissionSection.Align := alBottom;
  PermissionSection.Height := 250;
  PermissionSection.BevelOuter := bvNone;
  PermissionSection.ShowCaption := False;
  PermissionSection.ParentBackground := False;
  PermissionSection.StyleElements := [];
  PermissionSection.Color := Body.SurfaceColor;

  LabelPermissions := TLabel.Create(Self);
  LabelPermissions.Parent := PermissionSection;
  LabelPermissions.Align := alTop;
  LabelPermissions.Caption := 'Permissions';
  LabelPermissions.AlignWithMargins := True;
  LabelPermissions.Margins.SetBounds(0, 4, 0, 4);
  LabelPermissions.StyleElements := [];
  LabelPermissions.Transparent := False;
  LabelPermissions.Color := PermissionSection.Color;

  PermissionsList := TCheckListBox.Create(Self);
  PermissionsList.Parent := PermissionSection;
  PermissionsList.Align := alClient;
  PermissionsList.AlignWithMargins := True;
  PermissionsList.Margins.SetBounds(0, 0, 0, 8);
end;

function TRolesScreen.EditorTitle(const AIsNew: Boolean): string;
begin
  if AIsNew then Result := 'New role' else Result := 'Edit role';
end;

function TRolesScreen.RowSummary(const ARow: TJSONObject): string;
begin
  Result := RowText(ARow, 'display_name');
end;

function TRolesScreen.SelectedPermissions: TArray<string>;
var I, N: Integer;
begin
  SetLength(Result, PermissionsList.Items.Count);
  N := 0;
  for I := 0 to PermissionsList.Items.Count - 1 do
    if PermissionsList.Checked[I] then
    begin
      Result[N] := PermissionsList.Items[I];
      Inc(N);
    end;
  SetLength(Result, N);
end;

procedure TRolesScreen.LoadRows;
var Rows: TArray<TRoleRow>; Total, I, J: Integer; Data: TJSONArray;
  Row: TJSONObject; Sort, Text: string; Perms: TJSONArray;
begin
  Sort := Grid.SortField;
  if Grid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
  FController.Load(Grid.SearchText, Sort, Grid.PageIndex + 1,
    Grid.PageSize, Rows, Total);
  Data := TJSONArray.Create;
  try
    for I := 0 to High(Rows) do
    begin
      Text := '';
      Perms := TJSONArray.Create;
      for J := 0 to High(Rows[I].Permissions) do
      begin
        Perms.Add(Rows[I].Permissions[J]);
        if Text <> '' then Text := Text + ', ';
        Text := Text + Rows[I].Permissions[J];
      end;
      Row := TJSONObject.Create;
      Row.AddPair('id', Rows[I].Id);
      Row.AddPair('code', Rows[I].Code);
      Row.AddPair('display_name', Rows[I].DisplayName);
      Row.AddPair('version', TJSONNumber.Create(Rows[I].Version));
      Row.AddPair('permissions', Perms);
      Row.AddPair('permissions_text', Text);
      Data.AddElement(Row);
    end;
    Grid.SetRows(Data, Total);
  finally
    Data.Free;
  end;
end;

procedure TRolesScreen.PopulateEditor(const ARow: TJSONObject);
var Permissions: TArray<string>; I: Integer;
begin
  EditCode.Text := RowText(ARow, 'code');
  EditDisplayName.Text := RowText(ARow, 'display_name');
  Permissions := RowTextArray(ARow, 'permissions');
  for I := 0 to PermissionsList.Items.Count - 1 do
    PermissionsList.Checked[I] :=
      ContainsText(Permissions, PermissionsList.Items[I]);
end;

procedure TRolesScreen.FocusEditor;
begin
  if EditCode.CanFocus then
    EditCode.SetFocus;
end;

function TRolesScreen.PersistEditor(out AError: string): Boolean;
begin
  Result := False;
  if not FController.Validate(EditCode.Text, EditDisplayName.Text, AError) then
    Exit;
  FController.Save(FEditingId, EditCode.Text, EditDisplayName.Text,
    SelectedPermissions, FEditingVersion);
  Result := True;
end;

procedure TRolesScreen.DeleteRow(const ARow: TJSONObject);
begin
  FController.Remove(RowText(ARow, 'id'), RowInt(ARow, 'version', 0));
end;

{ TAuditScreen }

constructor TAuditScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
end;

procedure TAuditScreen.Build;
begin
  inherited Build;
  FController := TEventController.Create(FApi);
  Search.TextHint := 'Search audit events by action...';
  AddColumn(Grid, 'When', 'occurred_at', ckDateTime, 160);
  AddColumn(Grid, 'Action', 'action', ckText, 180);
  AddColumn(Grid, 'Entity', 'entity_type', ckTwoLine, 170);
  AddColumn(Grid, 'Actor', 'actor_id', ckText, 200);
  AddColumn(Grid, 'Correlation', 'correlation_id', ckText, 220);
end;

function TAuditScreen.CanWrite: Boolean;
begin
  Result := False;
end;

function TAuditScreen.CanDelete: Boolean;
begin
  Result := False;
end;

procedure TAuditScreen.LoadRows;
var Rows: TArray<TEventRow>; Total, I: Integer; Data: TJSONArray;
  Row: TJSONObject; Sort: string;
begin
  Sort := Grid.SortField;
  if Grid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
  FController.LoadAudit(Grid.SearchText, Sort, Grid.PageIndex + 1,
    Grid.PageSize, Rows, Total);
  Data := TJSONArray.Create;
  try
    for I := 0 to High(Rows) do
    begin
      Row := TJSONObject.Create;
      Row.AddPair('id', Rows[I].Id);
      Row.AddPair('occurred_at', Rows[I].OccurredAt);
      Row.AddPair('action', Rows[I].Action);
      Row.AddPair('entity_type', Rows[I].EntityType + ' ' + Rows[I].EntityId);
      Row.AddPair('actor_id', Rows[I].ActorId);
      Row.AddPair('correlation_id', Rows[I].CorrelationId);
      Data.AddElement(Row);
    end;
    Grid.SetRows(Data, Total);
  finally
    Data.Free;
  end;
end;

{ TLogsScreen }

constructor TLogsScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
end;

procedure TLogsScreen.Build;
begin
  inherited Build;
  FController := TEventController.Create(FApi);
  Search.TextHint := 'Search technical logs by event name...';
  AddColumn(Grid, 'When', 'occurred_at', ckDateTime, 160);
  AddColumn(Grid, 'Level', 'level', ckText, 100);
  AddColumn(Grid, 'Event', 'event_name', ckText, 200);
  AddColumn(Grid, 'Message', 'message', ckTwoLine, 340);
  AddColumn(Grid, 'Correlation', 'correlation_id', ckText, 220);
end;

function TLogsScreen.CanWrite: Boolean;
begin
  Result := False;
end;

function TLogsScreen.CanDelete: Boolean;
begin
  Result := False;
end;

procedure TLogsScreen.LoadRows;
var Rows: TArray<TLogRow>; Total, I: Integer; Data: TJSONArray;
  Row: TJSONObject; Sort: string;
begin
  Sort := Grid.SortField;
  if Grid.SortDescending and (Sort <> '') then Sort := '-' + Sort;
  FController.LoadLogs(Grid.SearchText, Sort, Grid.PageIndex + 1,
    Grid.PageSize, Rows, Total);
  Data := TJSONArray.Create;
  try
    for I := 0 to High(Rows) do
    begin
      Row := TJSONObject.Create;
      Row.AddPair('id', Rows[I].Id);
      Row.AddPair('occurred_at', Rows[I].OccurredAt);
      Row.AddPair('level', Rows[I].Level);
      Row.AddPair('event_name', Rows[I].EventName);
      Row.AddPair('message', Rows[I].MessageText);
      Row.AddPair('correlation_id', Rows[I].CorrelationId);
      Data.AddElement(Row);
    end;
    Grid.SetRows(Data, Total);
  finally
    Data.Free;
  end;
end;

{ TSettingsScreen }

constructor TSettingsScreen.CreateScreen(AOwner: TComponent;
  const AApi: TBlueprintApiClient; const ASession: TSessionInfo);
begin
  inherited CreateScreen(AOwner, AApi, ASession);
end;

procedure TSettingsScreen.Build;
var Prefs: TPreferences; Card, About: TRhemCard; I: Integer; Info: TLabel;
begin
  inherited Build;
  FController := TSettingsController.Create(FApi);

  Card := TRhemCard.Create(Self);
  Card.Parent := Body;
  Card.Align := alTop;
  Card.Variant := cvCard;
  Card.AutoSize := False;
  Card.Height := 268;
  Card.Title := 'Appearance';
  Card.Description := 'Theme and palette are stored per user by the API.';
  Card.Padding.SetBounds(1, 12, 1, 1);

  BtnLight := TRhemButton.Create(Self);
  BtnLight.Parent := Card;
  BtnLight.Align := alNone;
  BtnLight.SetBounds(16, 88, 120, 36);
  BtnLight.Caption := 'Light';
  BtnLight.IconName := 'sun';
  BtnLight.Kind := bkSecondary;
  BtnLight.OnClick := LightClick;

  BtnDark := TRhemButton.Create(Self);
  BtnDark.Parent := Card;
  BtnDark.Align := alNone;
  BtnDark.SetBounds(144, 88, 120, 36);
  BtnDark.Caption := 'Dark';
  BtnDark.IconName := 'moon';
  BtnDark.Kind := bkSecondary;
  BtnDark.OnClick := DarkClick;

  Info := TLabel.Create(Self);
  Info.Parent := Card;
  Info.SetBounds(16, 134, 120, 20);
  Info.Caption := 'Palette';
  Info.StyleElements := [];
  Info.Transparent := False;
  Info.Color := Card.SurfaceColor;

  PaletteBox := TComboBox.Create(Self);
  PaletteBox.Parent := Card;
  PaletteBox.SetBounds(16, 156, 220, 25);
  PaletteBox.Style := csDropDownList;
  // Follow the Rhema tokens instead of the VCL style hook so the selector
  // stays legible in both the light and the dark appearance.
  PaletteBox.StyleElements := [];
  PaletteBox.Color := Card.SurfaceColor;
  PaletteBox.Font.Color := TRhemTheme.Tokens.Text;
  for I := Low(PaletteNames) to High(PaletteNames) do
    PaletteBox.Items.Add(PaletteNames[I]);

  BtnSave := TRhemButton.Create(Self);
  BtnSave.Parent := Card;
  BtnSave.Align := alNone;
  BtnSave.SetBounds(16, 200, 130, 36);
  BtnSave.Caption := 'Save';
  BtnSave.IconName := 'save';
  BtnSave.Kind := bkPrimary;
  BtnSave.OnClick := SaveClick;

  Status := TRhemStatusIndicator.Create(Self);
  Status.Parent := Card;
  Status.Align := alNone;
  Status.SetBounds(160, 204, 380, 28);
  Status.Visible := False;
  Status.Style := ssPill;
  Status.Tone := rtSuccess;

  About := TRhemCard.Create(Self);
  About.Parent := Body;
  About.Align := alClient;
  About.Variant := cvSubtle;
  About.AutoSize := False;
  About.Title := 'About';
  About.Description := 'Delphi AI Blueprint demo';
  About.AlignWithMargins := True;
  About.Margins.SetBounds(0, 16, 0, 0);
  About.Padding.SetBounds(1, 12, 1, 12);

  Info := TLabel.Create(Self);
  Info.Parent := About;
  Info.Align := alTop;
  Info.AlignWithMargins := True;
  Info.Margins.SetBounds(16, 8, 16, 0);
  Info.WordWrap := True;
  Info.StyleElements := [];
  Info.Transparent := False;
  Info.Color := About.SurfaceColor;
  Info.Caption :=
    'Reference application for Delphi 13 Florence: Horse REST API, ' +
    'Trysil repository layer, Firebird 5 Embedded database and Rhema VCL ' +
    'desktop. Domain and application layers do not depend on the UI, the ' +
    'HTTP framework or the database driver.' + sLineBreak + sLineBreak +
    'The desktop only talks to the API. Sign-in, permissions, audit and ' +
    'technical logs are enforced by the server.';

  Prefs.ThemeMode := 'light';
  Prefs.Palette := 'sage-green';
  try
    Prefs := FController.Load;
  except
    on E: Exception do
    begin
      Status.Tone := rtWarning;
      Status.Caption := 'Using defaults: ' + E.Message;
      Status.Visible := True;
    end;
  end;
  if Prefs.ThemeMode = 'dark' then
  begin
    BtnDark.Kind := bkPrimary;
    BtnLight.Kind := bkSecondary;
  end
  else
  begin
    BtnLight.Kind := bkPrimary;
    BtnDark.Kind := bkSecondary;
  end;
  I := PaletteBox.Items.IndexOf(PaletteDisplayName(Prefs.Palette));
  if I < 0 then I := 0;
  PaletteBox.ItemIndex := I;
end;

function TSettingsScreen.ModeCode: string;
begin
  // The VCL styles imply their own light/dark appearance, so the stored pair
  // stays consistent even when the operator only changes the palette.
  if SameText(PaletteCode, 'windows-modern') then Result := 'light'
  else if SameText(PaletteCode, 'glow') then Result := 'dark'
  else if BtnDark.Kind = bkPrimary then Result := 'dark'
  else Result := 'light';
end;

function TSettingsScreen.PaletteCode: string;
begin
  if (PaletteBox.ItemIndex >= 0) and
     (PaletteBox.ItemIndex <= High(PaletteCodes)) then
    Result := PaletteCodes[PaletteBox.ItemIndex]
  else
    Result := 'sage-green';
end;

procedure TSettingsScreen.LightClick(Sender: TObject);
begin
  BtnLight.Kind := bkPrimary;
  BtnDark.Kind := bkSecondary;
end;

procedure TSettingsScreen.DarkClick(Sender: TObject);
begin
  BtnDark.Kind := bkPrimary;
  BtnLight.Kind := bkSecondary;
end;

procedure TSettingsScreen.SaveClick(Sender: TObject);
var Prefs: TPreferences;
begin
  try
    Prefs := FController.Save(ModeCode, PaletteCode);
    Status.Tone := rtSuccess;
    Status.Caption := 'Preferences saved (' + Prefs.ThemeMode + ', ' +
      Prefs.Palette + ').';
    Status.Visible := True;
  except
    on E: Exception do
    begin
      Status.Tone := rtDanger;
      Status.Caption := E.Message;
      Status.Visible := True;
      Exit;
    end;
  end;
  if Assigned(FOnPreferencesSaved) then FOnPreferencesSaved(Self);
end;

function CreateScreen(const AKind: TScreenKind; AOwner: TComponent;
  const AApi: TBlueprintApiClient;
  const ASession: TSessionInfo): TBlueprintScreen;
begin
  case AKind of
    skDashboard: Result := TDashboardScreen.CreateScreen(AOwner, AApi, ASession);
    skCustomers: Result := TCustomersScreen.CreateScreen(AOwner, AApi, ASession);
    skUsers: Result := TUsersScreen.CreateScreen(AOwner, AApi, ASession);
    skRoles: Result := TRolesScreen.CreateScreen(AOwner, AApi, ASession);
    skAudit: Result := TAuditScreen.CreateScreen(AOwner, AApi, ASession);
    skLogs: Result := TLogsScreen.CreateScreen(AOwner, AApi, ASession);
  else
    Result := TSettingsScreen.CreateScreen(AOwner, AApi, ASession);
  end;
end;

end.
