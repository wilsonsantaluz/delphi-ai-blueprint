unit Blueprint.Api.Customers.Controller;

// Customer REST controller. Each action binds the request, obtains one use
// case from the feature module, executes and frees it, and maps the result.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TCustomersController = class
  public
    [HttpGet('/customers')]
    function List(AContext: IHttpContext): IResult;
    [HttpPost('/customers')]
    function Post(AContext: IHttpContext): IResult;
    [HttpGet('/customers/{id}')]
    function Get(AContext: IHttpContext): IResult;
    [HttpPut('/customers/{id}')]
    function Put(AContext: IHttpContext): IResult;
    [HttpDelete('/customers/{id}')]
    function Delete(AContext: IHttpContext): IResult;
  end;

implementation

uses
  System.JSON,
  Blueprint.Domain.Core.Paging,
  Blueprint.Application.Customers.Types,
  Blueprint.Application.Customers.CreateCustomer,
  Blueprint.Application.Customers.UpdateCustomer,
  Blueprint.Application.Customers.DeleteCustomer,
  Blueprint.Application.Customers.GetCustomer,
  Blueprint.Application.Customers.ListCustomers,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.RequestContext,
  Blueprint.Api.Customers.Contracts,
  Blueprint.Api.Customers.Module;

function TCustomersController.List(AContext: IHttpContext): IResult;
var
  Query: TPageQuery;
  UseCase: TListCustomers;
  Outcome: TCustomerListResult;
begin
  Query := PageFrom(AContext);
  UseCase := TCustomersModule.ListCustomers(RequestOf(AContext));
  try
    Outcome := UseCase.Execute(Query);
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TCustomerPage>(CustomerPageOf(Outcome, Query)));
end;

function TCustomersController.Post(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TCreateCustomerInput;
  UseCase: TCreateCustomer;
  Outcome: TCustomerResult;
begin
  Body := ParseBody(AContext);
  try
    Input.Name := FieldText(Body, 'name');
    Input.Email := FieldText(Body, 'email');
  finally
    Body.Free;
  end;
  UseCase := TCustomersModule.CreateCustomer(RequestOf(AContext));
  try
    Outcome := UseCase.Execute(Input);
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(201,
    TValue.From<TCustomerResponse>(CustomerOf(Outcome)),
    ETagOf(Outcome.Version), '/v1/customers/' + Outcome.Id);
end;

function TCustomersController.Get(AContext: IHttpContext): IResult;
var
  UseCase: TGetCustomer;
  Outcome: TCustomerResult;
begin
  UseCase := TCustomersModule.GetCustomer(RequestOf(AContext));
  try
    Outcome := UseCase.Execute(RouteId(AContext));
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TCustomerResponse>(CustomerOf(Outcome)),
    ETagOf(Outcome.Version));
end;

function TCustomersController.Put(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TUpdateCustomerInput;
  UseCase: TUpdateCustomer;
  Outcome: TCustomerResult;
begin
  Input.ExpectedVersion := IfMatchVersion(AContext);
  Input.Id := RouteId(AContext);
  Body := ParseBody(AContext);
  try
    Input.Name := FieldText(Body, 'name');
    Input.Email := FieldText(Body, 'email');
  finally
    Body.Free;
  end;
  UseCase := TCustomersModule.UpdateCustomer(RequestOf(AContext));
  try
    Outcome := UseCase.Execute(Input);
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TCustomerResponse>(CustomerOf(Outcome)),
    ETagOf(Outcome.Version));
end;

function TCustomersController.Delete(AContext: IHttpContext): IResult;
var
  Input: TDeleteCustomerInput;
  UseCase: TDeleteCustomer;
begin
  Input.Id := RouteId(AContext);
  Input.ExpectedVersion := IfMatchVersion(AContext);
  UseCase := TCustomersModule.DeleteCustomer(RequestOf(AContext));
  try
    UseCase.Execute(Input);
  finally
    UseCase.Free;
  end;
  Result := TApiNoContentResult.Create;
end;

initialization
  TCustomersController.ClassName;

end.
