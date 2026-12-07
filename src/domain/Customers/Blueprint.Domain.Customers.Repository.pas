unit Blueprint.Domain.Customers.Repository;

// Persistence ports of the Customers feature. ICustomerRepository loads and
// stores the TCustomer aggregate; ICustomerQueries serves the list screen with
// a flat read model and never materializes entities.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Customers.Customer;

type
  // FindById transfers ownership of the returned entity to the caller
  // (nil when absent). Add/UpdateIfVersion borrow the entity.
  ICustomerRepository = interface
    ['{F41B6EA1-D9BE-4B8D-9C6F-DC7FFB2C1433}']
    function FindById(const AId: string): TCustomer;
    procedure Add(const ACustomer: TCustomer);
    function UpdateIfVersion(const ACustomer: TCustomer;
      const AExpectedVersion: Integer): Boolean;
    function DeleteIfVersion(const AId: string;
      const AExpectedVersion: Integer): Boolean;
  end;

  TCustomerSummary = record
    Id: string;
    Name: string;
    Email: string;
    Version: Integer;
  end;

  ICustomerQueries = interface
    ['{F64420C0-3D7F-4FFD-BB7F-9BA5C1CB01C9}']
    function List(const AQuery: TPageQuery; out ATotal: Integer): TArray<TCustomerSummary>;
  end;

implementation

end.
