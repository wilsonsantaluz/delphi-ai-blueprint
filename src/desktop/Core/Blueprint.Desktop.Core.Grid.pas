unit Blueprint.Desktop.Core.Grid;

// Generic binding between typed rows and a Rhema data grid. The columns live
// in the screen's DFM (Header.Columns, FieldName = snake_case of the record
// field); this unit only moves rows in and out, and drives the client/server
// paging switch. It has no knowledge of any feature: a feature needs its own
// adapter only when a column cannot be expressed as a record field.

interface

uses
  System.SysUtils, System.JSON,
  RhemaVCL.DataGrid,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Core.Records;

type
  TPageSource<T> = reference to function(const ARequest: TPageRequest;
    out ATotal: Integer): TArray<T>;

  TGridBinder = class
  public
    class procedure Show<T>(const AGrid: TRhemDataGrid; const ARows: TArray<T>;
      const ATotal: Integer); static;
    // False when no row is focused.
    class function Selected<T>(const AGrid: TRhemDataGrid; out ARow: T): Boolean; static;
    // The grid's current search, sort and page as an API request.
    class function RequestOf(const AGrid: TRhemDataGrid): TPageRequest; static;
    // Loads rows from ASource into the grid. In client mode the first page of
    // up to MaxPageSize rows is fetched once and the grid filters, sorts and
    // pages locally; when the API holds more rows the grid switches to server
    // mode and every query goes to the API. Failures are shown in the grid.
    class procedure Load<T>(const AGrid: TRhemDataGrid;
      const ASource: TPageSource<T>; const ALoadingText: string); static;
  end;

implementation

class procedure TGridBinder.Show<T>(const AGrid: TRhemDataGrid;
  const ARows: TArray<T>; const ATotal: Integer);
var
  Data: TJSONArray;
begin
  Data := TJsonRecords.ArrayToJson<T>(ARows);
  try
    AGrid.SetRows(Data, ATotal);
  finally
    Data.Free;
  end;
end;

class function TGridBinder.Selected<T>(const AGrid: TRhemDataGrid;
  out ARow: T): Boolean;
var
  Row: TJSONObject;
begin
  Row := AGrid.FocusedRow;
  Result := Row <> nil;
  if Result then
    ARow := TJsonRecords.FromJson<T>(Row)
  else
    ARow := Default(T);
end;

class function TGridBinder.RequestOf(const AGrid: TRhemDataGrid): TPageRequest;
var
  Sort: string;
begin
  Sort := AGrid.SortField;
  if AGrid.SortDescending and (Sort <> '') then
    Sort := '-' + Sort;
  Result := TPageRequest.Make(AGrid.SearchText, Sort, AGrid.PageIndex + 1,
    AGrid.PageSize);
end;

class procedure TGridBinder.Load<T>(const AGrid: TRhemDataGrid;
  const ASource: TPageSource<T>; const ALoadingText: string);
var
  Rows: TArray<T>;
  Total: Integer;
begin
  AGrid.ShowLoading(ALoadingText);
  try
    if AGrid.DataMode = dmClient then
    begin
      Rows := ASource(TPageRequest.Make('', '', 1, MaxPageSize), Total);
      if Total > Length(Rows) then
      begin
        AGrid.DataMode := dmServer;
        Rows := ASource(RequestOf(AGrid), Total);
      end;
    end
    else
      Rows := ASource(RequestOf(AGrid), Total);
    Show<T>(AGrid, Rows, Total);
  except
    on E: Exception do
      AGrid.ShowError(E.Message);
  end;
end;

end.
