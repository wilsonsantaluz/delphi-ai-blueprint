unit Blueprint.Api.Customers.Contracts;

// Wire contracts of the Customers endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Application.Customers.Types;

type
  TCustomerResponse = record
    id: string;
    name: string;
    email: string;
    version: Integer;
  end;

  TCustomerPage = record
    items: TArray<TCustomerResponse>;
    total: Integer;
    page: Integer;
    page_size: Integer;
    sort: string;
  end;

function CustomerOf(const AValue: TCustomerResult): TCustomerResponse;
function CustomerPageOf(const AValue: TCustomerListResult;
  const AQuery: TPageQuery): TCustomerPage;

implementation

function CustomerOf(const AValue: TCustomerResult): TCustomerResponse;
begin
  Result.id := AValue.Id;
  Result.name := AValue.Name;
  Result.email := AValue.Email;
  Result.version := AValue.Version;
end;

function CustomerPageOf(const AValue: TCustomerListResult;
  const AQuery: TPageQuery): TCustomerPage;
var
  I: Integer;
begin
  SetLength(Result.items, Length(AValue.Items));
  for I := 0 to High(AValue.Items) do
    Result.items[I] := CustomerOf(AValue.Items[I]);
  Result.total := AValue.Total;
  Result.page := AQuery.Page;
  Result.page_size := AQuery.PageSize;
  Result.sort := AQuery.Sort;
end;

end.
