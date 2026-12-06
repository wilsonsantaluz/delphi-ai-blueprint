unit Blueprint.Application.Customers.UpdateCustomer;

// Use case: rename and re-address a customer under optimistic concurrency.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Application.Authorization,
  Blueprint.Application.Customers.Types;

type
  TUpdateCustomer = class
  private
    FRepository: ICustomerRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IAuditWriter;
  public
    constructor Create(const ARepository: ICustomerRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IAuditWriter);
    function Execute(const AInput: TUpdateCustomerInput): TCustomerResult;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Entities.Customer,
  Blueprint.Domain.Errors;

constructor TUpdateCustomer.Create(const ARepository: ICustomerRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
  const AAudit: IAuditWriter);
begin
  inherited Create;
  if (ARepository = nil) or (AUnitOfWork = nil) or (APolicy = nil) or
     (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRepository := ARepository;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
  FAudit := AAudit;
end;

function TUpdateCustomer.Execute(const AInput: TUpdateCustomerInput): TCustomerResult;
var
  Customer: TCustomer;
begin
  FPolicy.Require('customers.write');
  if AInput.ExpectedVersion < 1 then
    raise EDomainValidation.Create('Expected version is required.');
  FUnitOfWork.BeginTransaction;
  try
    Customer := FRepository.FindById(AInput.Id);
    try
      if Customer = nil then
        raise ECustomerNotFound.Create('Customer not found.');
      if Customer.Version <> AInput.ExpectedVersion then
        raise ECustomerVersionConflict.Create('Customer was modified.');
      Customer.Rename(AInput.Name);
      Customer.ChangeEmail(AInput.Email);
      if not FRepository.UpdateIfVersion(Customer, AInput.ExpectedVersion) then
        raise ECustomerVersionConflict.Create('Customer was modified.');
      Customer.MarkPersistedVersion(AInput.ExpectedVersion + 1);
      FAudit.Append('customers.updated', Customer.Id);
      FUnitOfWork.Commit;
      Result := TCustomerResult.FromEntity(Customer);
    finally
      Customer.Free;
    end;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
end;

end.
