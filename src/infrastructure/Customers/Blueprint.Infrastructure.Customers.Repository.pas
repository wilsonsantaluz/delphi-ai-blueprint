unit Blueprint.Infrastructure.Customers.Repository;

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Customers.Customer,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Infrastructure.Core.Repository;

type
  TCustomerRepository = class(TSqlRepository, ICustomerRepository)
  public
    function FindById(const AId: string): TCustomer;
    procedure Add(const ACustomer: TCustomer);
    function UpdateIfVersion(const ACustomer: TCustomer; const AExpectedVersion: Integer): Boolean;
    function DeleteIfVersion(const AId: string; const AExpectedVersion: Integer): Boolean;
  end;
  TCustomerQueries = class(TSqlRepository, ICustomerQueries)
  public
    function List(const Q: TPageQuery; out Total: Integer): TArray<TCustomerSummary>;
  end;

implementation

uses
  System.Generics.Collections,
  FireDAC.Comp.Client,
  FireDAC.Stan.Param,
  Trysil.Types,
  Trysil.Attributes;

type
  [TTable('CUSTOMERS')]
  [TSequence('SEQ_CUSTOMERS')]
  // FRowId is only referenced through the Trysil attributes: it maps the
  // technical primary key, which must never be exposed outside persistence.
  {$HINTS OFF}
  TCustomerRow = class
  private
    [TPrimaryKey] [TColumn('ROWID')]
    FRowId: TTPrimaryKey;
    [TColumn('ID')]
    FId: string;
    [TColumn('NAME')]
    FName: string;
    [TColumn('EMAIL')]
    FEmail: string;
    [TColumn('VERSION')]
    FVersion: Integer;
  end;
  {$HINTS ON}

function TCustomerRepository.FindById(const AId: string): TCustomer;
var Q: TFDQuery; Row: TCustomerRow;
begin
  Result := nil;
  Q := Query('SELECT ROWID FROM CUSTOMERS WHERE ID = :id');
  try
    Q.ParamByName('id').AsString := AId;
    Q.Open;
    if Q.Eof then Exit;
    // Context owns Row; the application receives an independent domain object.
    Row := FSession.OrmContext.Get<TCustomerRow>(Q.FieldByName('ROWID').AsInteger);
    FSession.OrmContext.Refresh<TCustomerRow>(Row);
    Result := TCustomer.Create(Row.FId, Row.FName, Row.FEmail, Row.FVersion);
  finally Q.Free end;
end;

procedure TCustomerRepository.Add(const ACustomer: TCustomer);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO CUSTOMERS (ID, NAME, EMAIL, VERSION) VALUES (:id, :name, NULLIF(:email, ''''), :version)');
  try
    Q.ParamByName('id').AsString := ACustomer.Id;
    Q.ParamByName('name').AsString := ACustomer.Name;
    Q.ParamByName('email').AsString := ACustomer.Email;
    Q.ParamByName('version').AsInteger := ACustomer.Version;
    Q.ExecSQL;
  finally Q.Free end;
end;

function TCustomerRepository.UpdateIfVersion(const ACustomer: TCustomer; const AExpectedVersion: Integer): Boolean;
var Q: TFDQuery;
begin
  Q := Query('UPDATE CUSTOMERS SET NAME = :name, EMAIL = NULLIF(:email, ''''), VERSION = VERSION + 1, UPDATED_AT = CURRENT_TIMESTAMP WHERE ID = :id AND VERSION = :version');
  try
    Q.ParamByName('id').AsString := ACustomer.Id;
    Q.ParamByName('name').AsString := ACustomer.Name;
    Q.ParamByName('email').AsString := ACustomer.Email;
    Q.ParamByName('version').AsInteger := AExpectedVersion;
    Q.ExecSQL;
    Result := Q.RowsAffected = 1;
  finally Q.Free end;
end;

function TCustomerRepository.DeleteIfVersion(const AId: string; const AExpectedVersion: Integer): Boolean;
var Q: TFDQuery;
begin
  Q := Query('DELETE FROM CUSTOMERS WHERE ID = :id AND VERSION = :version');
  try
    Q.ParamByName('id').AsString := AId;
    Q.ParamByName('version').AsInteger := AExpectedVersion;
    Q.ExecSQL;
    Result := Q.RowsAffected = 1;
  finally Q.Free end;
end;

function TCustomerQueries.List(const Q: TPageQuery; out Total: Integer): TArray<TCustomerSummary>;
var Data: TFDQuery; Items: TList<TCustomerSummary>; Item: TCustomerSummary;
begin
  Data := Page('CUSTOMERS', 'NAME', 'ID',
    ['NAME', 'EMAIL', 'VERSION'], Q, Total);
  Items := TList<TCustomerSummary>.Create;
  try while not Data.Eof do begin
    Item.Id := Data.FieldByName('ID').AsString; Item.Name := Data.FieldByName('NAME').AsString;
    Item.Email := Data.FieldByName('EMAIL').AsString; Item.Version := Data.FieldByName('VERSION').AsInteger;
    Items.Add(Item); Data.Next;
  end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;

end.
