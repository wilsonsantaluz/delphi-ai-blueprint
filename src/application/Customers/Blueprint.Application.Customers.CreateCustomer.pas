unit Blueprint.Application.Customers.CreateCustomer;

// Use case: create one customer and record the audit event in the same
// transaction.

interface

uses
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Core.Audit,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Customers.Types;

type
  TCreateCustomer = class
  private
    FRepository: ICustomerRepository;
    FUnitOfWork: IUnitOfWork;
    FIds: IIdGenerator;
    FPolicy: IIdentityPolicy;
    FAudit: IAuditWriter;
  public
    constructor Create(const ARepository: ICustomerRepository;
      const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
      const APolicy: IIdentityPolicy; const AAudit: IAuditWriter);
    function Execute(const AInput: TCreateCustomerInput): TCustomerResult;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Customers.Customer;

constructor TCreateCustomer.Create(const ARepository: ICustomerRepository;
  const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
  const APolicy: IIdentityPolicy; const AAudit: IAuditWriter);
begin
  inherited Create;
  if (ARepository = nil) or (AUnitOfWork = nil) or (AIds = nil) or
     (APolicy = nil) or (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRepository := ARepository;
  FUnitOfWork := AUnitOfWork;
  FIds := AIds;
  FPolicy := APolicy;
  FAudit := AAudit;
end;

function TCreateCustomer.Execute(const AInput: TCreateCustomerInput): TCustomerResult;
var
  Customer: TCustomer;
begin
  FPolicy.Require('customers.write');
  Customer := TCustomer.Create(FIds.NewId, AInput.Name, AInput.Email);
  try
    FUnitOfWork.BeginTransaction;
    try
      FRepository.Add(Customer);
      FAudit.Append('customers.created', 'customers', Customer.Id);
      FUnitOfWork.Commit;
      Result := TCustomerResult.FromEntity(Customer);
    except
      FUnitOfWork.Rollback;
      raise;
    end;
  finally
    Customer.Free;
  end;
end;

end.
