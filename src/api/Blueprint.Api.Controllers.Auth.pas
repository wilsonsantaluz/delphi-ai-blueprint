unit Blueprint.Api.Controllers.Auth;

// Authentication and permission controllers. Each action delegates to one
// explicit application use case; the login throttle is transport policy.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TAuthController = class
  public
    [HttpPost('/auth/login')]
    function Login(AContext: IHttpContext): IResult;
    [HttpPost('/auth/logout')]
    function Logout(AContext: IHttpContext): IResult;
    [HttpGet('/auth/me')]
    function Me(AContext: IHttpContext): IResult;
    [HttpGet('/permissions')]
    function Permissions(AContext: IHttpContext): IResult;
  end;

implementation

uses
  System.SysUtils,
  System.JSON,
  System.Classes,
  System.SyncObjs,
  System.Generics.Collections,
  System.DateUtils,
  Blueprint.Domain.Errors,
  Blueprint.Domain.Management,
  Blueprint.Application.Authentication.Types,
  Blueprint.Api.Contracts,
  Blueprint.Api.Transport,
  Blueprint.Api.Errors,
  Blueprint.Api.Scope;

type
  TLoginThrottle = class
  public
    Failures: Integer;
    WindowStart: TDateTime;
    BlockedUntil: TDateTime;
  end;

var
  FThrottle: TDictionary<string, TLoginThrottle>;
  FThrottleLock: TCriticalSection;

procedure RequireIdentity(const AScope: TApiScope);
begin
  if AScope.Identity.UserId = '' then
    raise EAuthentication.Create('Authentication required.');
end;

function ThrottleKey(AContext: IHttpContext; const ALogin: string): string;
begin
  Result := LowerCase(Trim(ALogin)) + '|' +
    AContext.Request.RemoteIpAddress;
end;

procedure CheckThrottle(const AKey: string);
var
  Item: TLoginThrottle;
  NowValue: TDateTime;
begin
  NowValue := Now;
  FThrottleLock.Enter;
  try
    if FThrottle.TryGetValue(AKey, Item) and (Item.BlockedUntil > NowValue) then
      raise ETooManyRequests.Create('Too many failed attempts. Retry later.');
  finally
    FThrottleLock.Leave;
  end;
end;

procedure RecordFailure(const AKey: string);
var
  Item: TLoginThrottle;
  NowValue: TDateTime;
begin
  NowValue := Now;
  FThrottleLock.Enter;
  try
    if not FThrottle.TryGetValue(AKey, Item) then
    begin
      Item := TLoginThrottle.Create;
      Item.WindowStart := NowValue;
      FThrottle.Add(AKey, Item);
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

procedure RecordSuccess(const AKey: string);
begin
  FThrottleLock.Enter;
  try
    FThrottle.Remove(AKey);
  finally
    FThrottleLock.Leave;
  end;
end;

function TAuthController.Login(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TLoginInput;
  Outcome: TLoginResult;
  Key: string;
begin
  Body := ParseBody(AContext);
  try
    Input.Login := FieldText(Body, 'login');
    Input.Password := FieldText(Body, 'password');
    Key := ThrottleKey(AContext, Input.Login);
    CheckThrottle(Key);
    try
      Outcome := ScopeOf(AContext).Login.Execute(Input);
    except
      RecordFailure(Key);
      raise;
    end;
    RecordSuccess(Key);
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(200, TValue.From<TSessionResponse>(
    SessionOf(Outcome)));
end;

function TAuthController.Logout(AContext: IHttpContext): IResult;
var
  Scope: TApiScope;
begin
  Scope := ScopeOf(AContext);
  RequireIdentity(Scope);
  Scope.Logout.Execute(Scope.Token);
  Result := TApiNoContentResult.Create;
end;

function TAuthController.Me(AContext: IHttpContext): IResult;
var
  Scope: TApiScope;
begin
  Scope := ScopeOf(AContext);
  RequireIdentity(Scope);
  Result := TApiJsonResult.Create(200, TValue.From<TIdentityResponse>(
    IdentityOf(Scope.Identity)));
end;

function TAuthController.Permissions(AContext: IHttpContext): IResult;
begin
  RequireIdentity(ScopeOf(AContext));
  Result := TApiJsonResult.Create(200, TValue.From<TPermissionsResponse>(
    PermissionsResponseOf));
end;

initialization
  TAuthController.ClassName;
  FThrottle := TDictionary<string, TLoginThrottle>.Create;
  FThrottleLock := TCriticalSection.Create;

finalization
  FThrottle.Free; // throttle entries are process-lifetime only
  FThrottleLock.Free;

end.
