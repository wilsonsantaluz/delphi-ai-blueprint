unit Blueprint.Application.Customers.DeleteCustomer;

// Use case: delete one customer under optimistic concurrency.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Application.Authorization,
  Blueprint.Application.Customers.Types;

type
  TDeleteCustomer = class
  private
    FRepository: ICustomerRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
    FAudit: IAuditWriter;
  public
    constructor Create(const ARepository: ICustomerRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy;
      const AAudit: IAuditWriter);
    procedure Execute(const AInput: TDeleteCustomerInput);
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Entities.Customer,
  Blueprint.Domain.Errors;

constructor TDeleteCustomer.Create(const ARepository: ICustomerRepository;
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

procedure TDeleteCustomer.Execute(const AInput: TDeleteCustomerInput);
var
  Customer: TCustomer;
begin
  FPolicy.Require('customers.delete');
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
    finally
      Customer.Free;
    end;
    if not FRepository.DeleteIfVersion(AInput.Id, AInput.ExpectedVersion) then
      raise ECustomerVersionConflict.Create('Customer was modified.');
    FAudit.Append('customers.deleted', AInput.Id);
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
end;

end.
