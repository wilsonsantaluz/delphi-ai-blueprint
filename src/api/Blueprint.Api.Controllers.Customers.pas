unit Blueprint.Api.Controllers.Customers;

// Customer REST controller. One action per explicit customer use case.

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
    function Create(AContext: IHttpContext): IResult;
    [HttpGet('/customers/{id}')]
    function Get(AContext: IHttpContext): IResult;
    [HttpPut('/customers/{id}')]
    function Update(AContext: IHttpContext): IResult;
    [HttpDelete('/customers/{id}')]
    function Delete(AContext: IHttpContext): IResult;
  end;

implementation

uses
  System.JSON,
  Blueprint.Domain.Management,
  Blueprint.Application.Customers.Types,
  Blueprint.Api.Contracts,
  Blueprint.Api.Transport,
  Blueprint.Api.Scope;

function TCustomersController.List(AContext: IHttpContext): IResult;
var
  Query: TPageQuery;
  Outcome: TCustomerListResult;
begin
  Query := PageFrom(AContext);
  Outcome := ScopeOf(AContext).ListCustomers.Execute(Query);
  Result := TApiJsonResult.Create(200,
    TValue.From<TCustomerPage>(CustomerPageOf(Outcome, Query)));
end;

function TCustomersController.Create(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TCreateCustomerInput;
  Outcome: TCustomerResult;
begin
  Body := ParseBody(AContext);
  try
    Input.Name := FieldText(Body, 'name');
    Input.Email := FieldText(Body, 'email');
    Outcome := ScopeOf(AContext).CreateCustomer.Execute(Input);
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(201,
    TValue.From<TCustomerResponse>(CustomerOf(Outcome)),
    ETagOf(Outcome.Version), '/v1/customers/' + Outcome.Id);
end;

function TCustomersController.Get(AContext: IHttpContext): IResult;
var
  Outcome: TCustomerResult;
begin
  Outcome := ScopeOf(AContext).GetCustomer.Execute(RouteId(AContext));
  Result := TApiJsonResult.Create(200,
    TValue.From<TCustomerResponse>(CustomerOf(Outcome)),
    ETagOf(Outcome.Version));
end;

function TCustomersController.Update(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TUpdateCustomerInput;
  Outcome: TCustomerResult;
begin
  Input.ExpectedVersion := IfMatchVersion(AContext);
  Input.Id := RouteId(AContext);
  Body := ParseBody(AContext);
  try
    Input.Name := FieldText(Body, 'name');
    Input.Email := FieldText(Body, 'email');
    Outcome := ScopeOf(AContext).UpdateCustomer.Execute(Input);
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TCustomerResponse>(CustomerOf(Outcome)),
    ETagOf(Outcome.Version));
end;

function TCustomersController.Delete(AContext: IHttpContext): IResult;
var
  Input: TDeleteCustomerInput;
begin
  Input.Id := RouteId(AContext);
  Input.ExpectedVersion := IfMatchVersion(AContext);
  ScopeOf(AContext).DeleteCustomer.Execute(Input);
  Result := TApiNoContentResult.Create;
end;

initialization
  TCustomersController.ClassName;

end.
