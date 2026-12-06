unit Blueprint.Api.Routes;

// REST controllers. Each handler adapts HTTP to one application use case and
// never opens a connection or embeds a business rule.

interface

procedure RegisterApiRoutes(const AConnectionName: string);

implementation

uses
  System.SysUtils, System.JSON, System.Generics.Collections, System.SyncObjs,
  System.DateUtils, Horse, Horse.Request, Horse.Response,
  Blueprint.Domain.Management, Blueprint.Application.Customers,
  Blueprint.Api.Common, Blueprint.Api.Scope;

type
  TLoginThrottle = class
  public
    Failures: Integer;
    WindowStart: TDateTime;
    BlockedUntil: TDateTime;
  end;

var
  FConnectionName: string;
  FThrottle: TDictionary<string, TLoginThrottle>;
  FThrottleLock: TCriticalSection;

function ScopeOf(const Req: THorseRequest): TApiScope;
begin
  Result := TApiScope(Req.Services.Resolve(TApiScope));
end;

procedure RequireIdentity(const Scope: TApiScope);
begin
  if Scope.Identity.UserId = '' then
    raise EAuthentication.Create('Authentication required.');
end;

function ThrottleKey(const Req: THorseRequest; const Login: string): string;
begin
  Result := LowerCase(Trim(Login)) + '|' + Req.RemoteAddr;
end;

procedure CheckThrottle(const Key: string);
var Item: TLoginThrottle; NowValue: TDateTime;
begin
  NowValue := Now;
  FThrottleLock.Enter;
  try
    if FThrottle.TryGetValue(Key, Item) and (Item.BlockedUntil > NowValue) then
      raise ETooManyRequests.Create('Too many failed attempts. Retry later.');
  finally
    FThrottleLock.Leave;
  end;
end;

procedure RecordFailure(const Key: string);
var Item: TLoginThrottle; NowValue: TDateTime;
begin
  NowValue := Now;
  FThrottleLock.Enter;
  try
    if not FThrottle.TryGetValue(Key, Item) then
    begin
      Item := TLoginThrottle.Create;
      Item.WindowStart := NowValue;
      FThrottle.Add(Key, Item);
    end;
    if MinutesBetween(NowValue, Item.WindowStart) >= 1 then
    begin
      Item.Failures := 0;
      Item.WindowStart := NowValue;
    end;
    Inc(Item.Failures);
    if Item.Failures >= 5 then
      Item.BlockedUntil := IncMinute(NowValue, 1);
  finally
    FThrottleLock.Leave;
  end;
end;

procedure RecordSuccess(const Key: string);
begin
  FThrottleLock.Enter;
  try
    FThrottle.Remove(Key);
  finally
    FThrottleLock.Leave;
  end;
end;

procedure RequestMiddleware(Req: THorseRequest; Res: THorseResponse;
  Next: TNextProc);
var Info: TRequestInfo; Scope: TApiScope;
begin
  Info := TRequestInfo.Create;
  Info.RequestId := CorrelationIdOf(Req);
  Res.AddHeader('X-Request-Id', Info.RequestId);
  try
    Info.Token := BearerTokenOf(Req);
  except
    Info.Free; // not yet owned by the request context
    raise;
  end;
  // From here the request context owns Info and the scope.
  Req.Services.Add(TRequestInfo, Info);
  Scope := TApiScope.Create(FConnectionName, Info.Token, Info.RequestId);
  Req.Services.Add(TApiScope, Scope);
  if Info.Token <> '' then Scope.Authenticate;
  Next;
end;

procedure Health(Req: THorseRequest; Res: THorseResponse);
var Value: TJSONObject;
begin
  Value := TJSONObject.Create;
  Value.AddPair('status', 'ok');
  SendJson(Res, 200, Value);
end;

procedure Login(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Session: TSessionDto; Key, LoginName: string;
begin
  Body := ParseBody(Req);
  try
    LoginName := FieldText(Body, 'login');
    Key := ThrottleKey(Req, LoginName);
    CheckThrottle(Key);
    try
      Session := ScopeOf(Req).Auth.Login(LoginName, FieldText(Body, 'password'));
    except
      RecordFailure(Key);
      raise;
    end;
    RecordSuccess(Key);
  finally
    Body.Free;
  end;
  SendJson(Res, 200, SessionJson(Session));
end;

procedure Logout(Req: THorseRequest; Res: THorseResponse);
var Scope: TApiScope;
begin
  Scope := ScopeOf(Req);
  RequireIdentity(Scope);
  Scope.Auth.Logout(Scope.Token);
  SendNoContent(Res);
end;

procedure Me(Req: THorseRequest; Res: THorseResponse);
var Scope: TApiScope;
begin
  Scope := ScopeOf(Req);
  RequireIdentity(Scope);
  SendJson(Res, 200, IdentityJson(Scope.Identity));
end;

procedure Permissions(Req: THorseRequest; Res: THorseResponse);
var Value: TJSONObject;
begin
  RequireIdentity(ScopeOf(Req));
  Value := TJSONObject.Create;
  Value.AddPair('permissions', PermissionJson);
  SendJson(Res, 200, Value);
end;

procedure ListCustomers(Req: THorseRequest; Res: THorseResponse);
var Q: TPageQuery; Items: TArray<TCustomerDto>; Total, I: Integer;
  Arr: TJSONArray; Page: TJSONObject;
begin
  Q := PageFrom(Req);
  Items := ScopeOf(Req).Admin.CustomerList(Q, Total);
  Arr := TJSONArray.Create;
  for I := 0 to High(Items) do Arr.Add(CustomerDtoJson(Items[I]));
  Page := PageJson(Arr, Total, Q);
  SendJson(Res, 200, Page);
end;

procedure GetCustomer(Req: THorseRequest; Res: THorseResponse);
var Value: TCustomerResult;
begin
  Value := ScopeOf(Req).Customers.GetCustomer(Req.Params['id']);
  SendJson(Res, 200, CustomerJson(Value), ETagOf(Value.Version));
end;

procedure CreateCustomer(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Value: TCustomerResult;
begin
  Body := ParseBody(Req);
  try
    Value := ScopeOf(Req).Customers.CreateCustomer(FieldText(Body, 'name'),
      FieldText(Body, 'email'));
  finally
    Body.Free;
  end;
  Res.AddHeader('Location', '/v1/customers/' + Value.Id);
  SendJson(Res, 201, CustomerJson(Value), ETagOf(Value.Version));
end;

procedure UpdateCustomer(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Value: TCustomerResult; Expected: Integer;
begin
  Expected := IfMatchVersion(Req);
  Body := ParseBody(Req);
  try
    Value := ScopeOf(Req).Customers.UpdateCustomer(Req.Params['id'],
      FieldText(Body, 'name'), FieldText(Body, 'email'), Expected);
  finally
    Body.Free;
  end;
  SendJson(Res, 200, CustomerJson(Value), ETagOf(Value.Version));
end;

procedure DeleteCustomer(Req: THorseRequest; Res: THorseResponse);
begin
  ScopeOf(Req).Customers.DeleteCustomer(Req.Params['id'], IfMatchVersion(Req));
  SendNoContent(Res);
end;

procedure ListUsers(Req: THorseRequest; Res: THorseResponse);
var Q: TPageQuery; Items: TArray<TAccountDto>; Total, I: Integer;
  Arr: TJSONArray; Page: TJSONObject;
begin
  Q := PageFrom(Req);
  Items := ScopeOf(Req).Admin.Users(Q, Total);
  Arr := TJSONArray.Create;
  for I := 0 to High(Items) do Arr.Add(AccountJson(Items[I]));
  Page := PageJson(Arr, Total, Q);
  SendJson(Res, 200, Page);
end;

function AccountFrom(const Body: TJSONObject; const Id: string): TAccountDto;
begin
  Result.Id := Id;
  Result.Login := FieldText(Body, 'login');
  Result.DisplayName := FieldText(Body, 'display_name');
  Result.Active := FieldBool(Body, 'active', True);
  Result.RoleIds := FieldStrings(Body, 'role_ids');
end;

procedure CreateUser(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Value: TAccountDto;
begin
  Body := ParseBody(Req);
  try
    Value := ScopeOf(Req).Admin.SaveUser(AccountFrom(Body, ''),
      FieldText(Body, 'password'), 0);
  finally
    Body.Free;
  end;
  Res.AddHeader('Location', '/v1/users/' + Value.Id);
  SendJson(Res, 201, AccountJson(Value), ETagOf(Value.Version));
end;

procedure UpdateUser(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Value: TAccountDto; Expected: Integer;
begin
  Expected := IfMatchVersion(Req);
  Body := ParseBody(Req);
  try
    Value := ScopeOf(Req).Admin.SaveUser(AccountFrom(Body, Req.Params['id']),
      FieldText(Body, 'password'), Expected);
  finally
    Body.Free;
  end;
  SendJson(Res, 200, AccountJson(Value), ETagOf(Value.Version));
end;

procedure DeleteUser(Req: THorseRequest; Res: THorseResponse);
begin
  ScopeOf(Req).Admin.DeleteUser(Req.Params['id'], IfMatchVersion(Req));
  SendNoContent(Res);
end;

procedure ListRoles(Req: THorseRequest; Res: THorseResponse);
var Q: TPageQuery; Items: TArray<TRoleDto>; Total, I: Integer;
  Arr: TJSONArray; Page: TJSONObject;
begin
  Q := PageFrom(Req);
  Items := ScopeOf(Req).Admin.Roles(Q, Total);
  Arr := TJSONArray.Create;
  for I := 0 to High(Items) do Arr.Add(RoleJson(Items[I]));
  Page := PageJson(Arr, Total, Q);
  SendJson(Res, 200, Page);
end;

function RoleFrom(const Body: TJSONObject; const Id: string): TRoleDto;
begin
  Result.Id := Id;
  Result.Code := FieldText(Body, 'code');
  Result.DisplayName := FieldText(Body, 'display_name');
  Result.Permissions := FieldStrings(Body, 'permissions');
end;

procedure CreateRole(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Value: TRoleDto;
begin
  Body := ParseBody(Req);
  try
    Value := ScopeOf(Req).Admin.SaveRole(RoleFrom(Body, ''), 0);
  finally
    Body.Free;
  end;
  Res.AddHeader('Location', '/v1/roles/' + Value.Id);
  SendJson(Res, 201, RoleJson(Value), ETagOf(Value.Version));
end;

procedure UpdateRole(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Value: TRoleDto; Expected: Integer;
begin
  Expected := IfMatchVersion(Req);
  Body := ParseBody(Req);
  try
    Value := ScopeOf(Req).Admin.SaveRole(RoleFrom(Body, Req.Params['id']), Expected);
  finally
    Body.Free;
  end;
  SendJson(Res, 200, RoleJson(Value), ETagOf(Value.Version));
end;

procedure DeleteRole(Req: THorseRequest; Res: THorseResponse);
begin
  ScopeOf(Req).Admin.DeleteRole(Req.Params['id'], IfMatchVersion(Req));
  SendNoContent(Res);
end;

procedure ListAudit(Req: THorseRequest; Res: THorseResponse);
var Q: TPageQuery; Items: TArray<TEventDto>; Total, I: Integer;
  Arr: TJSONArray; Page: TJSONObject;
begin
  Q := PageFrom(Req);
  Items := ScopeOf(Req).Admin.Audit(Q, Total);
  Arr := TJSONArray.Create;
  for I := 0 to High(Items) do Arr.Add(EventJson(Items[I]));
  Page := PageJson(Arr, Total, Q);
  SendJson(Res, 200, Page);
end;

procedure ListLogs(Req: THorseRequest; Res: THorseResponse);
var Q: TPageQuery; Items: TArray<TLogDto>; Total, I: Integer;
  Arr: TJSONArray; Page: TJSONObject;
begin
  Q := PageFrom(Req);
  Items := ScopeOf(Req).Admin.Logs(Q, Total);
  Arr := TJSONArray.Create;
  for I := 0 to High(Items) do Arr.Add(LogJson(Items[I]));
  Page := PageJson(Arr, Total, Q);
  SendJson(Res, 200, Page);
end;

procedure Dashboard(Req: THorseRequest; Res: THorseResponse);
begin
  SendJson(Res, 200, DashboardJson(ScopeOf(Req).Admin.Dashboard));
end;

procedure GetPreferences(Req: THorseRequest; Res: THorseResponse);
begin
  SendJson(Res, 200, PreferencesJson(ScopeOf(Req).Admin.Preferences));
end;

procedure SavePreferences(Req: THorseRequest; Res: THorseResponse);
var Body: TJSONObject; Value: TPreferencesDto;
begin
  Body := ParseBody(Req);
  try
    Value.ThemeMode := FieldText(Body, 'theme_mode');
    Value.Palette := FieldText(Body, 'palette');
    Value := ScopeOf(Req).Admin.SavePreferences(Value);
  finally
    Body.Free;
  end;
  SendJson(Res, 200, PreferencesJson(Value));
end;

procedure RegisterApiRoutes(const AConnectionName: string);
begin
  FConnectionName := AConnectionName;
  InstallApiErrorHandler;
  THorse.Use(RequestMiddleware);

  THorse.Get('/health', Health);

  THorse.Post('/v1/auth/login', Login);
  THorse.Post('/v1/auth/logout', Logout);
  THorse.Get('/v1/auth/me', Me);
  THorse.Get('/v1/permissions', Permissions);

  THorse.Get('/v1/customers', ListCustomers);
  THorse.Post('/v1/customers', CreateCustomer);
  THorse.Get('/v1/customers/:id', GetCustomer);
  THorse.Put('/v1/customers/:id', UpdateCustomer);
  THorse.Delete('/v1/customers/:id', DeleteCustomer);

  THorse.Get('/v1/users', ListUsers);
  THorse.Post('/v1/users', CreateUser);
  THorse.Put('/v1/users/:id', UpdateUser);
  THorse.Delete('/v1/users/:id', DeleteUser);

  THorse.Get('/v1/roles', ListRoles);
  THorse.Post('/v1/roles', CreateRole);
  THorse.Put('/v1/roles/:id', UpdateRole);
  THorse.Delete('/v1/roles/:id', DeleteRole);

  THorse.Get('/v1/audit-logs', ListAudit);
  THorse.Get('/v1/system-logs', ListLogs);
  THorse.Get('/v1/dashboard', Dashboard);

  THorse.Get('/v1/settings/preferences', GetPreferences);
  THorse.Put('/v1/settings/preferences', SavePreferences);
end;

initialization
  FThrottle := TDictionary<string, TLoginThrottle>.Create;
  FThrottleLock := TCriticalSection.Create;

finalization
  FThrottle.Free; // throttle entries are process-lifetime only
  FThrottleLock.Free;

end.
