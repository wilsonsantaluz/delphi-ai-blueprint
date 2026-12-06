unit Blueprint.Domain.Ports;

interface

uses Blueprint.Domain.Entities.Customer;

type
  // FindById transfers ownership of the returned entity to the caller.
  // Add/Update borrow the passed entity and never own it.
  ICustomerRepository = interface
    ['{F41B6EA1-D9BE-4B8D-9C6F-DC7FFB2C1433}']
    function FindById(const AId: string): TCustomer;
    procedure Add(const ACustomer: TCustomer);
    function UpdateIfVersion(const ACustomer: TCustomer;
      const AExpectedVersion: Integer): Boolean;
    function DeleteIfVersion(const AId: string;
      const AExpectedVersion: Integer): Boolean;
  end;

  // One implementation per request; nested transactions are forbidden.
  IUnitOfWork = interface
    ['{B938D924-296B-4099-91AB-4BBFC6213DA7}']
    procedure BeginTransaction;
    procedure Commit;
    procedure Rollback;
  end;

  IIdGenerator = interface
    ['{A71998DD-2B8B-4252-B9F1-80FD7A858394}']
    function NewId: string;
  end;

  IAuthorization = interface
    ['{B6DB177D-BF3F-43F8-8F7C-1CF0F6216D27}']
    procedure Require(const APermission: string);
  end;

  IAuditWriter = interface
    ['{E18A86CC-4C41-4B44-92CE-4B76656C0737}']
    procedure Append(const AAction, AEntityId: string);
  end;

implementation

end.
