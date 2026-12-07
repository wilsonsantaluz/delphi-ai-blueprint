unit Blueprint.Api.Controllers.Roles;

// Role-management REST controller. One action per explicit role use case.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TRolesController = class
  public
    [HttpGet('/roles')]
    function List(AContext: IHttpContext): IResult;
    [HttpPost('/roles')]
    function Post(AContext: IHttpContext): IResult;
    [HttpPut('/roles/{id}')]
    function Put(AContext: IHttpContext): IResult;
    [HttpDelete('/roles/{id}')]
    function Delete(AContext: IHttpContext): IResult;
  end;

implementation

uses
  System.JSON,
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Roles.Role,
  Blueprint.Application.Roles.Types,
  Blueprint.Api.Contracts,
  Blueprint.Api.Transport,
  Blueprint.Api.Scope;

function TRolesController.List(AContext: IHttpContext): IResult;
var
  Query: TPageQuery;
  Outcome: TRoleListResult;
begin
  Query := PageFrom(AContext);
  Outcome := ScopeOf(AContext).ListRoles.Execute(Query);
  Result := TApiJsonResult.Create(200,
    TValue.From<TRolePage>(RolePageOf(Outcome, Query)));
end;

function TRolesController.Post(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TCreateRoleInput;
  Outcome: TRole;
begin
  Body := ParseBody(AContext);
  try
    Input.Code := FieldText(Body, 'code');
    Input.DisplayName := FieldText(Body, 'display_name');
    Input.Permissions := FieldStrings(Body, 'permissions');
    Outcome := ScopeOf(AContext).CreateRole.Execute(Input);
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(201,
    TValue.From<TRoleResponse>(RoleOfDto(Outcome)),
    ETagOf(Outcome.Version), '/v1/roles/' + Outcome.Id);
end;

function TRolesController.Put(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TUpdateRoleInput;
  Outcome: TRole;
begin
  Input.ExpectedVersion := IfMatchVersion(AContext);
  Input.Id := RouteId(AContext);
  Body := ParseBody(AContext);
  try
    Input.Code := FieldText(Body, 'code');
    Input.DisplayName := FieldText(Body, 'display_name');
    Input.Permissions := FieldStrings(Body, 'permissions');
    Outcome := ScopeOf(AContext).UpdateRole.Execute(Input);
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TRoleResponse>(RoleOfDto(Outcome)),
    ETagOf(Outcome.Version));
end;

function TRolesController.Delete(AContext: IHttpContext): IResult;
var
  Input: TDeleteRoleInput;
begin
  Input.Id := RouteId(AContext);
  Input.ExpectedVersion := IfMatchVersion(AContext);
  ScopeOf(AContext).DeleteRole.Execute(Input);
  Result := TApiNoContentResult.Create;
end;

initialization
  TRolesController.ClassName;

end.
