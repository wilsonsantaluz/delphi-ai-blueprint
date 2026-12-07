unit Blueprint.Infrastructure.Core.Repository;

interface

uses
  FireDAC.Comp.Client,
  Blueprint.Domain.Core.Paging,
  Blueprint.Infrastructure.Core.Persistence;

type
  // Generic SQL helpers shared by the feature repositories. Holds the request
  // session only through its interface (reference counted).
  TSqlRepository = class(TInterfacedObject)
  protected
    FSession: IDbSession;
    function Query(const Sql: string): TFDQuery;
    function Page(const TableName, SearchColumn, KeyColumn: string;
      const AllowedSort: array of string; const Request: TPageQuery;
      out Total: Integer): TFDQuery;
    function Strings(const Sql, Id: string): TArray<string>;
    procedure ExecuteId(const Sql, Id: string);
  public
    constructor Create(const ASession: IDbSession);
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  FireDAC.Stan.Param,
  Blueprint.Domain.Core.Errors;

constructor TSqlRepository.Create(const ASession: IDbSession);
begin
  inherited Create;
  FSession := ASession;
end;
function TSqlRepository.Query(const Sql: string): TFDQuery;
begin Result := FSession.NewQuery(Sql) end;
// Maps an API sort token to a whitelisted column. Entries are either
// 'COLUMN' (same name on both sides) or 'api_field=COLUMN'. The column is
// taken from this list, never from the request, so it cannot inject SQL.
function SortColumnOf(const Request: TPageQuery; const AllowedSort: array of string;
  const DefaultColumn: string; out Descending: Boolean): string;
var Spec, Entry, FieldName, Column: string; I, P: Integer;
begin
  Descending := False;
  Spec := Trim(Request.Sort);
  if Spec = '' then Exit(DefaultColumn);
  if Spec[1] = '-' then
  begin
    Descending := True;
    Spec := Copy(Spec, 2, MaxInt);
  end;
  for I := Low(AllowedSort) to High(AllowedSort) do
  begin
    Entry := AllowedSort[I];
    P := Pos('=', Entry);
    if P = 0 then
    begin
      FieldName := Entry;
      Column := Entry;
    end
    else
    begin
      FieldName := Copy(Entry, 1, P - 1);
      Column := Copy(Entry, P + 1, MaxInt);
    end;
    if SameText(FieldName, Spec) then Exit(UpperCase(Column));
  end;
  raise EDomainValidation.Create('Unsupported sort field: ' + Spec + '.');
end;
function TSqlRepository.Page(const TableName, SearchColumn, KeyColumn: string;
  const AllowedSort: array of string; const Request: TPageQuery;
  out Total: Integer): TFDQuery;
var Q: TFDQuery; Direction, Column: string; Descending: Boolean;
begin
  Request.Validate;
  Q := Query('SELECT COUNT(*) AS N FROM ' + TableName + ' WHERE ' + SearchColumn + ' CONTAINING :search');
  try Q.ParamByName('search').AsString := Request.Search; Q.Open; Total := Q.FieldByName('N').AsInteger
  finally Q.Free end;
  Column := SortColumnOf(Request, AllowedSort, SearchColumn, Descending);
  Direction := ' ASC'; if Descending then Direction := ' DESC';
  // The key column breaks ties so rows never repeat or vanish across pages.
  Result := Query('SELECT * FROM ' + TableName + ' WHERE ' + SearchColumn + ' CONTAINING :search ORDER BY ' + Column + Direction + ', ' + KeyColumn + ' ASC ROWS :first TO :last');
  try
    Result.ParamByName('search').AsString := Request.Search;
    Result.ParamByName('first').AsInteger := (Request.Page - 1) * Request.PageSize + 1;
    Result.ParamByName('last').AsInteger := Request.Page * Request.PageSize;
    Result.Open;
  except Result.Free; raise end;
end;
function TSqlRepository.Strings(const Sql, Id: string): TArray<string>;
var Q: TFDQuery; Items: TList<string>;
begin
  Q := Query(Sql); Items := TList<string>.Create;
  try Q.ParamByName('id').AsString := Id; Q.Open;
    while not Q.Eof do begin Items.Add(Q.Fields[0].AsString); Q.Next end;
    Result := Items.ToArray;
  finally Items.Free; Q.Free end;
end;
procedure TSqlRepository.ExecuteId(const Sql, Id: string);
var Q: TFDQuery;
begin Q := Query(Sql); try Q.ParamByName('id').AsString := Id; Q.ExecSQL finally Q.Free end end;

end.
