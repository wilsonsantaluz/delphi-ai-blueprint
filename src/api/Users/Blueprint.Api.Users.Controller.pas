unit Blueprint.Api.Users.Controller;

// User-management REST controller. One action per explicit user use case.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TUsersController = class
  public
    [HttpGet('/users')]
    function List(AContext: IHttpContext): IResult;
    [HttpPost('/users')]
    function Post(AContext: IHttpContext): IResult;
    [HttpPut('/users/{id}')]
    function Put(AContext: IHttpContext): IResult;
    [HttpDelete('/users/{id}')]
    function Delete(AContext: IHttpContext): IResult;
  end;

implementation

uses
  System.JSON,
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Users.Account,
  Blueprint.Application.Users.Types,
  Blueprint.Application.Users.ListUsers,
  Blueprint.Application.Users.CreateUser,
  Blueprint.Application.Users.UpdateUser,
  Blueprint.Application.Users.DeleteUser,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.RequestContext,
  Blueprint.Api.Users.Contracts,
  Blueprint.Api.Users.Module;

function TUsersController.List(AContext: IHttpContext): IResult;
var
  UseCase: TListUsers;
  Query: TPageQuery;
  Outcome: TUserListResult;
begin
  Query := PageFrom(AContext);
  UseCase := TUsersModule.ListUsers(RequestOf(AContext));
  try
    Outcome := UseCase.Execute(Query);
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TAccountPage>(AccountPageOf(Outcome, Query)));
end;

function TUsersController.Post(AContext: IHttpContext): IResult;
var
  UseCase: TCreateUser;
  Body: TJSONObject;
  Input: TCreateUserInput;
  Outcome: TAccount;
begin
  Body := ParseBody(AContext);
  try
    Input.Login := FieldText(Body, 'login');
    Input.DisplayName := FieldText(Body, 'display_name');
    Input.Active := FieldBool(Body, 'active', True);
    Input.RoleIds := FieldStrings(Body, 'role_ids');
    Input.Password := FieldText(Body, 'password');
    UseCase := TUsersModule.CreateUser(RequestOf(AContext));
    try
      Outcome := UseCase.Execute(Input);
    finally
      UseCase.Free;
    end;
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(201,
    TValue.From<TAccountResponse>(AccountOfDto(Outcome)),
    ETagOf(Outcome.Version), '/v1/users/' + Outcome.Id);
end;

function TUsersController.Put(AContext: IHttpContext): IResult;
var
  UseCase: TUpdateUser;
  Body: TJSONObject;
  Input: TUpdateUserInput;
  Outcome: TAccount;
begin
  Input.ExpectedVersion := IfMatchVersion(AContext);
  Input.Id := RouteId(AContext);
  Body := ParseBody(AContext);
  try
    Input.Login := FieldText(Body, 'login');
    Input.DisplayName := FieldText(Body, 'display_name');
    Input.Active := FieldBool(Body, 'active', True);
    Input.RoleIds := FieldStrings(Body, 'role_ids');
    Input.Password := FieldText(Body, 'password');
    UseCase := TUsersModule.UpdateUser(RequestOf(AContext));
    try
      Outcome := UseCase.Execute(Input);
    finally
      UseCase.Free;
    end;
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TAccountResponse>(AccountOfDto(Outcome)),
    ETagOf(Outcome.Version));
end;

function TUsersController.Delete(AContext: IHttpContext): IResult;
var
  UseCase: TDeleteUser;
  Input: TDeleteUserInput;
begin
  Input.Id := RouteId(AContext);
  Input.ExpectedVersion := IfMatchVersion(AContext);
  UseCase := TUsersModule.DeleteUser(RequestOf(AContext));
  try
    UseCase.Execute(Input);
  finally
    UseCase.Free;
  end;
  Result := TApiNoContentResult.Create;
end;

initialization
  TUsersController.ClassName;

end.
