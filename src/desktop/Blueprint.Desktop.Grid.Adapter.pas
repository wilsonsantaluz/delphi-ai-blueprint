unit Blueprint.Desktop.Grid.Adapter;

// The single place where typed rows become Rhema grid JSON, and where the
// selected grid row becomes a typed row again. Views never import System.JSON;
// controllers never touch grid JSON. Keeping the conversion here satisfies the
// "one adapter" rule in the implementation contract.

interface

uses
  System.SysUtils, System.JSON, System.Generics.Collections,
  RhemaVCL.Controls, RhemaVCL.DataGrid,
  Blueprint.Desktop.Api;

type
  TGridRows = class
  public
    class procedure AddColumn(const AGrid: TRhemDataGrid; const ACaption,
      AField: string; const AKind: TRhemColumnKind; const AWidth: Integer;
      const ASortable: Boolean = True);
    class procedure ShowCustomers(const AGrid: TRhemDataGrid;
      const ARows: TArray<TCustomerRow>; const ATotal: Integer);
    class procedure ShowUsers(const AGrid: TRhemDataGrid;
      const ARows: TArray<TAccountRow>; const ARoles: TArray<TRoleRow>;
      const ATotal: Integer);
    class procedure ShowRoles(const AGrid: TRhemDataGrid;
      const ARows: TArray<TRoleRow>; const ATotal: Integer);
    class procedure ShowEvents(const AGrid: TRhemDataGrid;
      const ARows: TArray<TEventRow>; const ATotal: Integer);
    class procedure ShowLogs(const AGrid: TRhemDataGrid;
      const ARows: TArray<TLogRow>; const ATotal: Integer);
    class function SelectedCustomer(const AGrid: TRhemDataGrid;
      out ARow: TCustomerRow): Boolean;
    class function SelectedUser(const AGrid: TRhemDataGrid;
      out ARow: TAccountRow): Boolean;
    class function SelectedRole(const AGrid: TRhemDataGrid;
      out ARow: TRoleRow): Boolean;
  end;

implementation

function ContainsText(const AValues: TArray<string>;
  const AValue: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(AValues) do
    if SameText(AValues[I], AValue) then Exit(True);
  Result := False;
end;

function RowText(const ARow: TJSONObject; const AName: string): string;
var
  Value: TJSONValue;
begin
  Result := '';
  if ARow = nil then Exit;
  Value := ARow.GetValue(AName);
  if (Value <> nil) and not (Value is TJSONNull) then Result := Value.Value;
end;

function RowInt(const ARow: TJSONObject; const AName: string;
  const ADefault: Integer): Integer;
var
  Value: TJSONValue;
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
var
  Value: TJSONValue;
begin
  Value := nil;
  if ARow <> nil then Value := ARow.GetValue(AName);
  if Value is TJSONBool then Result := TJSONBool(Value).AsBoolean
  else Result := ADefault;
end;

function RowTextArray(const ARow: TJSONObject;
  const AName: string): TArray<string>;
var
  Value: TJSONValue;
  Items: TJSONArray;
  List: TList<string>;
  I: Integer;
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

function RoleText(const ARoleIds: TArray<string>;
  const ARoles: TArray<TRoleRow>): string;
var
  I, J: Integer;
begin
  Result := '';
  for I := 0 to High(ARoleIds) do
    for J := 0 to High(ARoles) do
      if SameText(ARoles[J].Id, ARoleIds[I]) then
      begin
        if Result <> '' then Result := Result + ', ';
        Result := Result + ARoles[J].Code;
        Break;
      end;
end;

{ TGridRows }

class procedure TGridRows.AddColumn(const AGrid: TRhemDataGrid;
  const ACaption, AField: string; const AKind: TRhemColumnKind;
  const AWidth: Integer; const ASortable: Boolean);
var
  Column: TRhemGridColumn;
begin
  Column := AGrid.Header.Columns.Add as TRhemGridColumn;
  Column.Text := ACaption;
  Column.FieldName := AField;
  Column.Kind := AKind;
  Column.Width := AWidth;
  // Computed columns have no database field for the API to sort by.
  Column.Sortable := ASortable;
end;

class procedure TGridRows.ShowCustomers(const AGrid: TRhemDataGrid;
  const ARows: TArray<TCustomerRow>; const ATotal: Integer);
var
  Data: TJSONArray;
  Row: TJSONObject;
  I: Integer;
begin
  Data := TJSONArray.Create;
  try
    for I := 0 to High(ARows) do
    begin
      Row := TJSONObject.Create;
      Row.AddPair('id', ARows[I].Id);
      Row.AddPair('name', ARows[I].Name);
      Row.AddPair('email', ARows[I].Email);
      Row.AddPair('version', TJSONNumber.Create(ARows[I].Version));
      Data.AddElement(Row);
    end;
    AGrid.SetRows(Data, ATotal);
  finally
    Data.Free;
  end;
end;

class procedure TGridRows.ShowUsers(const AGrid: TRhemDataGrid;
  const ARows: TArray<TAccountRow>; const ARoles: TArray<TRoleRow>;
  const ATotal: Integer);
var
  Data: TJSONArray;
  Row: TJSONObject;
  Ids: TJSONArray;
  I, J: Integer;
begin
  Data := TJSONArray.Create;
  try
    for I := 0 to High(ARows) do
    begin
      Ids := TJSONArray.Create;
      for J := 0 to High(ARows[I].RoleIds) do
        Ids.Add(ARows[I].RoleIds[J]);
      Row := TJSONObject.Create;
      Row.AddPair('id', ARows[I].Id);
      Row.AddPair('login', ARows[I].Login);
      Row.AddPair('display_name', ARows[I].DisplayName);
      Row.AddPair('active', TJSONBool.Create(ARows[I].Active));
      Row.AddPair('version', TJSONNumber.Create(ARows[I].Version));
      Row.AddPair('role_ids', Ids);
      Row.AddPair('roles_text', RoleText(ARows[I].RoleIds, ARoles));
      Data.AddElement(Row);
    end;
    AGrid.SetRows(Data, ATotal);
  finally
    Data.Free;
  end;
end;

class procedure TGridRows.ShowRoles(const AGrid: TRhemDataGrid;
  const ARows: TArray<TRoleRow>; const ATotal: Integer);
var
  Data: TJSONArray;
  Row: TJSONObject;
  Perms: TJSONArray;
  I, J: Integer;
  Text: string;
begin
  Data := TJSONArray.Create;
  try
    for I := 0 to High(ARows) do
    begin
      Text := '';
      Perms := TJSONArray.Create;
      for J := 0 to High(ARows[I].Permissions) do
      begin
        Perms.Add(ARows[I].Permissions[J]);
        if Text <> '' then Text := Text + ', ';
        Text := Text + ARows[I].Permissions[J];
      end;
      Row := TJSONObject.Create;
      Row.AddPair('id', ARows[I].Id);
      Row.AddPair('code', ARows[I].Code);
      Row.AddPair('display_name', ARows[I].DisplayName);
      Row.AddPair('version', TJSONNumber.Create(ARows[I].Version));
      Row.AddPair('permissions', Perms);
      Row.AddPair('permissions_text', Text);
      Data.AddElement(Row);
    end;
    AGrid.SetRows(Data, ATotal);
  finally
    Data.Free;
  end;
end;

class procedure TGridRows.ShowEvents(const AGrid: TRhemDataGrid;
  const ARows: TArray<TEventRow>; const ATotal: Integer);
var
  Data: TJSONArray;
  Row: TJSONObject;
  I: Integer;
begin
  Data := TJSONArray.Create;
  try
    for I := 0 to High(ARows) do
    begin
      Row := TJSONObject.Create;
      Row.AddPair('id', ARows[I].Id);
      Row.AddPair('occurred_at', ARows[I].OccurredAt);
      Row.AddPair('action', ARows[I].Action);
      Row.AddPair('entity_type', ARows[I].EntityType + ' ' + ARows[I].EntityId);
      Row.AddPair('actor_id', ARows[I].ActorId);
      Row.AddPair('correlation_id', ARows[I].CorrelationId);
      Data.AddElement(Row);
    end;
    AGrid.SetRows(Data, ATotal);
  finally
    Data.Free;
  end;
end;

class procedure TGridRows.ShowLogs(const AGrid: TRhemDataGrid;
  const ARows: TArray<TLogRow>; const ATotal: Integer);
var
  Data: TJSONArray;
  Row: TJSONObject;
  I: Integer;
begin
  Data := TJSONArray.Create;
  try
    for I := 0 to High(ARows) do
    begin
      Row := TJSONObject.Create;
      Row.AddPair('id', ARows[I].Id);
      Row.AddPair('occurred_at', ARows[I].OccurredAt);
      Row.AddPair('level', ARows[I].Level);
      Row.AddPair('event_name', ARows[I].EventName);
      Row.AddPair('message', ARows[I].MessageText);
      Row.AddPair('correlation_id', ARows[I].CorrelationId);
      Data.AddElement(Row);
    end;
    AGrid.SetRows(Data, ATotal);
  finally
    Data.Free;
  end;
end;

class function TGridRows.SelectedCustomer(const AGrid: TRhemDataGrid;
  out ARow: TCustomerRow): Boolean;
var
  Value: TJSONObject;
begin
  Value := AGrid.FocusedRow;
  Result := Value <> nil;
  if not Result then Exit;
  ARow.Id := RowText(Value, 'id');
  ARow.Name := RowText(Value, 'name');
  ARow.Email := RowText(Value, 'email');
  ARow.Version := RowInt(Value, 'version', 0);
end;

class function TGridRows.SelectedUser(const AGrid: TRhemDataGrid;
  out ARow: TAccountRow): Boolean;
var
  Value: TJSONObject;
begin
  Value := AGrid.FocusedRow;
  Result := Value <> nil;
  if not Result then Exit;
  ARow.Id := RowText(Value, 'id');
  ARow.Login := RowText(Value, 'login');
  ARow.DisplayName := RowText(Value, 'display_name');
  ARow.Active := RowBool(Value, 'active', True);
  ARow.Version := RowInt(Value, 'version', 0);
  ARow.RoleIds := RowTextArray(Value, 'role_ids');
end;

class function TGridRows.SelectedRole(const AGrid: TRhemDataGrid;
  out ARow: TRoleRow): Boolean;
var
  Value: TJSONObject;
begin
  Value := AGrid.FocusedRow;
  Result := Value <> nil;
  if not Result then Exit;
  ARow.Id := RowText(Value, 'id');
  ARow.Code := RowText(Value, 'code');
  ARow.DisplayName := RowText(Value, 'display_name');
  ARow.Version := RowInt(Value, 'version', 0);
  ARow.Permissions := RowTextArray(Value, 'permissions');
end;

end.
