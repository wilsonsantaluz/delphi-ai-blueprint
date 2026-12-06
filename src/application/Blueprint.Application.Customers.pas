unit Blueprint.Application.Customers;

interface

uses System.SysUtils, Blueprint.Domain.Entities.Customer, Blueprint.Domain.Ports;

type
  TCustomerResult = record
    Id: string;
    Name: string;
    Email: string;
    Version: Integer;
    class function FromEntity(const ACustomer: TCustomer): TCustomerResult; static;
  end;

  // The API converts these results into JSON/ETags; this unit knows no HTTP.
  TCustomersUseCase = class
  private
    FRepository: ICustomerRepository;
    FUnitOfWork: IUnitOfWork;
    FIds: IIdGenerator;
    FAccess: IAuthorization;
    FAudit: IAuditWriter;
  public
    constructor Create(const ARepository: ICustomerRepository;
      const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
      const AAccess: IAuthorization; const AAudit: IAuditWriter);
    function CreateCustomer(const AName, AEmail: string): TCustomerResult;
    function GetCustomer(const AId: string): TCustomerResult;
    function UpdateCustomer(const AId, AName, AEmail: string;
      const AExpectedVersion: Integer): TCustomerResult;
    procedure DeleteCustomer(const AId: string; const AExpectedVersion: Integer);
  end;

implementation

uses Blueprint.Domain.Errors;

class function TCustomerResult.FromEntity(const ACustomer: TCustomer): TCustomerResult;
begin
  Result.Id := ACustomer.Id;
  Result.Name := ACustomer.Name;
  Result.Email := ACustomer.Email;
  Result.Version := ACustomer.Version;
end;

constructor TCustomersUseCase.Create(const ARepository: ICustomerRepository;
  const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
  const AAccess: IAuthorization; const AAudit: IAuditWriter);
begin
  inherited Create;
  if (ARepository = nil) or (AUnitOfWork = nil) or (AIds = nil) or
     (AAccess = nil) or (AAudit = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRepository := ARepository;
  FUnitOfWork := AUnitOfWork;
  FIds := AIds;
  FAccess := AAccess;
  FAudit := AAudit;
end;

function TCustomersUseCase.CreateCustomer(const AName, AEmail: string): TCustomerResult;
var
  Customer: TCustomer;
begin
  FAccess.Require('customers.write');
  Customer := TCustomer.Create(FIds.NewId, AName, AEmail);
  try
    FUnitOfWork.BeginTransaction;
    try
      FRepository.Add(Customer);
      FAudit.Append('customers.created', Customer.Id);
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

function TCustomersUseCase.GetCustomer(const AId: string): TCustomerResult;
var
  Customer: TCustomer;
begin
  FAccess.Require('customers.read');
  if AId = '' then
    raise EDomainValidation.Create('Customer ID is required.');
  FUnitOfWork.BeginTransaction;
  try
    Customer := FRepository.FindById(AId);
    try
      if Customer = nil then
        raise ECustomerNotFound.Create('Customer not found.');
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

function TCustomersUseCase.UpdateCustomer(const AId, AName, AEmail: string;
  const AExpectedVersion: Integer): TCustomerResult;
var
  Customer: TCustomer;
begin
  FAccess.Require('customers.write');
  if AExpectedVersion < 1 then
    raise EDomainValidation.Create('Expected version is required.');
  FUnitOfWork.BeginTransaction;
  try
    Customer := FRepository.FindById(AId);
    try
      if Customer = nil then
        raise ECustomerNotFound.Create('Customer not found.');
      if Customer.Version <> AExpectedVersion then
        raise ECustomerVersionConflict.Create('Customer was modified.');
      Customer.Rename(AName);
      Customer.ChangeEmail(AEmail);
      if not FRepository.UpdateIfVersion(Customer, AExpectedVersion) then
        raise ECustomerVersionConflict.Create('Customer was modified.');
      Customer.MarkPersistedVersion(AExpectedVersion + 1);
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

procedure TCustomersUseCase.DeleteCustomer(const AId: string;
  const AExpectedVersion: Integer);
var
  Customer: TCustomer;
begin
  FAccess.Require('customers.delete');
  if AExpectedVersion < 1 then
    raise EDomainValidation.Create('Expected version is required.');
  FUnitOfWork.BeginTransaction;
  try
    Customer := FRepository.FindById(AId);
    try
      if Customer = nil then
        raise ECustomerNotFound.Create('Customer not found.');
      if Customer.Version <> AExpectedVersion then
        raise ECustomerVersionConflict.Create('Customer was modified.');
    finally
      Customer.Free;
    end;
    if not FRepository.DeleteIfVersion(AId, AExpectedVersion) then
      raise ECustomerVersionConflict.Create('Customer was modified.');
    FAudit.Append('customers.deleted', AId);
    FUnitOfWork.Commit;
  except
    FUnitOfWork.Rollback;
    raise;
  end;
end;

end.
