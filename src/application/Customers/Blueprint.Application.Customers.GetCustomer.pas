unit Blueprint.Application.Customers.GetCustomer;

// Use case: read one customer by external UUID.

interface

uses
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Customers.Types;

type
  TGetCustomer = class
  private
    FRepository: ICustomerRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const ARepository: ICustomerRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AId: string): TCustomerResult;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Customers.Customer,
  Blueprint.Domain.Core.Errors;

constructor TGetCustomer.Create(const ARepository: ICustomerRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (ARepository = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRepository := ARepository;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TGetCustomer.Execute(const AId: string): TCustomerResult;
var
  Customer: TCustomer;
begin
  FPolicy.Require('customers.read');
  if AId = '' then
    raise EDomainValidation.Create('Customer ID is required.');
  FUnitOfWork.BeginTransaction;
  try
    Customer := FRepository.FindById(AId);
    try
      if Customer = nil then
        raise ENotFound.Create('Customer not found.');
      Result := TCustomerResult.FromEntity(Customer);
    finally
      Customer.Free;
    end;
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
end;

end.
