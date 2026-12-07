unit Blueprint.Api.Customers.Module;

// Composition of the Customers use cases from the request context
// (registration point: may name infrastructure). Each factory returns a new
// use case owned by the caller, which frees it after Execute.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Customers.CreateCustomer,
  Blueprint.Application.Customers.UpdateCustomer,
  Blueprint.Application.Customers.DeleteCustomer,
  Blueprint.Application.Customers.GetCustomer,
  Blueprint.Application.Customers.ListCustomers;

type
  TCustomersModule = class sealed
  public
    class function CreateCustomer(const ARequest: TApiRequestContext): TCreateCustomer; static;
    class function UpdateCustomer(const ARequest: TApiRequestContext): TUpdateCustomer; static;
    class function DeleteCustomer(const ARequest: TApiRequestContext): TDeleteCustomer; static;
    class function GetCustomer(const ARequest: TApiRequestContext): TGetCustomer; static;
    class function ListCustomers(const ARequest: TApiRequestContext): TListCustomers; static;
  end;

implementation

uses
  Blueprint.Domain.Customers.Repository,
  Blueprint.Infrastructure.Persistence,
  Blueprint.Infrastructure.Management;

class function TCustomersModule.CreateCustomer(
  const ARequest: TApiRequestContext): TCreateCustomer;
var
  Data: TRequestPersistence;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Result := TCreateCustomer.Create(Data, Data, Data, ARequest.Policy, Data);
end;

class function TCustomersModule.UpdateCustomer(
  const ARequest: TApiRequestContext): TUpdateCustomer;
var
  Data: TRequestPersistence;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Result := TUpdateCustomer.Create(Data, Data, ARequest.Policy, Data);
end;

class function TCustomersModule.DeleteCustomer(
  const ARequest: TApiRequestContext): TDeleteCustomer;
var
  Data: TRequestPersistence;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Result := TDeleteCustomer.Create(Data, Data, ARequest.Policy, Data);
end;

class function TCustomersModule.GetCustomer(
  const ARequest: TApiRequestContext): TGetCustomer;
var
  Data: TRequestPersistence;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Result := TGetCustomer.Create(Data, Data, ARequest.Policy);
end;

class function TCustomersModule.ListCustomers(
  const ARequest: TApiRequestContext): TListCustomers;
var
  Data: TRequestPersistence;
  Queries: ICustomerQueries;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Queries := TCustomerQueries.Create(Data);
  Result := TListCustomers.Create(Queries, Data, ARequest.Policy);
end;

end.
