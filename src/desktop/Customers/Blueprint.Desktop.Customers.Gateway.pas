unit Blueprint.Desktop.Customers.Gateway;

// The Customers screen's view of the API: paths and payload records of
// /v1/customers. Field names map to the JSON contract in snake_case.

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Paging;

type
  TCustomerRow = record
    Id: string;
    Name: string;
    Email: string;
    Version: Integer;
  end;

  TCustomerInput = record
    Name: string;
    Email: string;
  end;

  ICustomersGateway = interface
    ['{8F3C2B71-5D4E-4A9B-8C17-3E6F2A1D9B40}']
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TCustomerRow>;
    function Insert(const AInput: TCustomerInput): TCustomerRow;
    function Update(const AId: string; const AInput: TCustomerInput;
      const AVersion: Integer): TCustomerRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

  TCustomersGateway = class(TInterfacedObject, ICustomersGateway)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TCustomerRow>;
    function Insert(const AInput: TCustomerInput): TCustomerRow;
    function Update(const AId: string; const AInput: TCustomerInput;
      const AVersion: Integer): TCustomerRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

implementation

const
  Path = '/v1/customers';

constructor TCustomersGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TCustomersGateway.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TCustomerRow>;
begin
  Result := FConnection.GetPage<TCustomerRow>(Path, ARequest, ATotal);
end;

function TCustomersGateway.Insert(const AInput: TCustomerInput): TCustomerRow;
begin
  Result := FConnection.PostRecord<TCustomerInput, TCustomerRow>(Path, AInput);
end;

function TCustomersGateway.Update(const AId: string;
  const AInput: TCustomerInput; const AVersion: Integer): TCustomerRow;
begin
  Result := FConnection.PutRecord<TCustomerInput, TCustomerRow>(
    Path + '/' + PathSegment(AId), AInput, AVersion);
end;

procedure TCustomersGateway.Delete(const AId: string; const AVersion: Integer);
begin
  FConnection.Delete(Path + '/' + PathSegment(AId), AVersion);
end;

end.
