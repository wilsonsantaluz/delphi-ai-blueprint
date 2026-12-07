unit Blueprint.Api.Identity.Controller;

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
  Blueprint.Application.Identity.Types,
  Blueprint.Application.Identity.Login,
  Blueprint.Application.Identity.Logout,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.Errors,
  Blueprint.Api.Core.RequestContext,
  Blueprint.Api.Identity.Contracts,
  Blueprint.Api.Identity.Module;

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
  UseCase: TLogin;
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
      UseCase := TIdentityModule.Login(RequestOf(AContext));
      try
        Outcome := UseCase.Execute(Input);
      finally
        UseCase.Free;
      end;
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
  Request: TApiRequestContext;
  UseCase: TLogout;
begin
  Request := RequestOf(AContext);
  Request.RequireIdentity;
  UseCase := TIdentityModule.Logout(Request);
  try
    UseCase.Execute(Request.Token);
  finally
    UseCase.Free;
  end;
  Result := TApiNoContentResult.Create;
end;

function TAuthController.Me(AContext: IHttpContext): IResult;
var
  Request: TApiRequestContext;
begin
  Request := RequestOf(AContext);
  Request.RequireIdentity;
  Result := TApiJsonResult.Create(200, TValue.From<TIdentityResponse>(
    IdentityOf(Request.Identity)));
end;

function TAuthController.Permissions(AContext: IHttpContext): IResult;
begin
  RequestOf(AContext).RequireIdentity;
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
