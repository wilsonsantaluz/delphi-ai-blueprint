unit Blueprint.Application.Customers.Types;

// Typed inputs and outputs shared by the customer use cases. These records
// never contain storage or HTTP types.

interface

uses
  Blueprint.Domain.Entities.Customer;

type
  TCustomerResult = record
    Id: string;
    Name: string;
    Email: string;
    Version: Integer;
    class function FromEntity(const ACustomer: TCustomer): TCustomerResult; static;
  end;

  TCustomerListResult = record
    Items: TArray<TCustomerResult>;
    Total: Integer;
  end;

  TCreateCustomerInput = record
    Name: string;
    Email: string;
  end;

  TUpdateCustomerInput = record
    Id: string;
    Name: string;
    Email: string;
    ExpectedVersion: Integer;
  end;

  TDeleteCustomerInput = record
    Id: string;
    ExpectedVersion: Integer;
  end;

implementation

class function TCustomerResult.FromEntity(
  const ACustomer: TCustomer): TCustomerResult;
begin
  Result.Id := ACustomer.Id;
  Result.Name := ACustomer.Name;
  Result.Email := ACustomer.Email;
  Result.Version := ACustomer.Version;
end;

end.
