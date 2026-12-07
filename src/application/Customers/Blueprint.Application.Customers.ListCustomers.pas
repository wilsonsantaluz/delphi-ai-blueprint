unit Blueprint.Application.Customers.ListCustomers;

// Use case: page the customer directory. Reads use the query port, which
// returns transport-neutral DTOs.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Customers.Types;

type
  TListCustomers = class
  private
    FQueries: ICustomerQueries;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const AQueries: ICustomerQueries;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AQuery: TPageQuery): TCustomerListResult;
  end;

implementation

uses
  System.SysUtils;

constructor TListCustomers.Create(const AQueries: ICustomerQueries;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (AQueries = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FQueries := AQueries;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TListCustomers.Execute(const AQuery: TPageQuery): TCustomerListResult;
var
  Items: TArray<TCustomerSummary>;
  Total, I: Integer;
begin
  FPolicy.Require('customers.read');
  AQuery.Validate;
  FUnitOfWork.BeginTransaction;
  try
    Items := FQueries.List(AQuery, Total);
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
  SetLength(Result.Items, Length(Items));
  for I := 0 to High(Items) do
  begin
    Result.Items[I].Id := Items[I].Id;
    Result.Items[I].Name := Items[I].Name;
    Result.Items[I].Email := Items[I].Email;
    Result.Items[I].Version := Items[I].Version;
  end;
  Result.Total := Total;
end;

end.
