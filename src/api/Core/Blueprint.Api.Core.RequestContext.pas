unit Blueprint.Api.Core.RequestContext;

// Per-HTTP-request context: the request's persistence owner, the bearer token,
// the correlation id, the resolved identity and its policy, and a best-effort
// diagnostic log. It names no feature and no infrastructure class: the
// persistence is an opaque interface that only the feature modules (which are
// registration points) turn back into the concrete infrastructure object.
//
// Ownership: the middleware creates one context per request, publishes it in
// the HTTP context items and frees it when the request ends. Feature modules
// build use cases from it; the action that obtains a use case frees it.

interface

uses
  Dext.Web.Interfaces,
  Blueprint.Domain.Core.Identity,
  Blueprint.Application.Core.Authorization;

type
  // Technical log sink supplied by the composition. Implementations write in
  // their own transaction and must never raise.
  IRequestLog = interface
    ['{5D0C2F43-1B8E-4E77-9F2A-0C6E9B3A7D15}']
    procedure Write(const ALevel, AEvent, AMessage: string);
  end;

  TApiRequestContext = class
  private
    FPersistence: IInterface;
    FToken: string;
    FCorrelationId: string;
    FIdentity: TIdentity;
    FPolicy: IIdentityPolicy;
    FLog: IRequestLog;
  public
    // APersistence is the request's unit of work owner; the context keeps the
    // last reference to it, so it is released with the context.
    constructor Create(const APersistence: IInterface;
      const AToken, ACorrelationId: string);
    destructor Destroy; override;
    // Replaces the anonymous identity after the bearer token was validated.
    procedure SignIn(const AIdentity: TIdentity);
    procedure RequireIdentity;
    // Best-effort technical log row; never raises.
    procedure LogEvent(const ALevel, AEvent, AMessage: string);
    procedure LogError(const AEvent, AMessage: string);
    property Persistence: IInterface read FPersistence;
    property Token: string read FToken;
    property CorrelationId: string read FCorrelationId;
    property Identity: TIdentity read FIdentity;
    property Policy: IIdentityPolicy read FPolicy;
    property Log: IRequestLog read FLog write FLog;
  end;

  // Builds the request context (persistence, diagnostics) and authenticates
  // it. Implemented by the composition root, which may name infrastructure
  // and the Identity feature; Core only calls it.
  IApiRequestComposition = interface
    ['{9E4B7A20-63C1-4A0D-8B5F-2D7E1C9A4F06}']
    function CreateRequest(const AToken, ACorrelationId: string): TApiRequestContext;
    procedure Authenticate(const ARequest: TApiRequestContext);
  end;

function RequestOf(AContext: IHttpContext): TApiRequestContext;
procedure SetRequestOf(AContext: IHttpContext; ARequest: TApiRequestContext);
procedure ClearRequestOf(AContext: IHttpContext);

implementation

uses
  System.SysUtils,
  System.Rtti,
  Blueprint.Domain.Core.Errors;

const
  RequestKey = 'blueprint.request';

function RequestOf(AContext: IHttpContext): TApiRequestContext;
var
  Value: TValue;
begin
  Result := nil;
  if (AContext = nil) or (AContext.Items = nil) then
    Exit;
  if AContext.Items.TryGetValue(RequestKey, Value) and Value.IsObject then
    Result := TApiRequestContext(Value.AsObject);
end;

procedure SetRequestOf(AContext: IHttpContext; ARequest: TApiRequestContext);
begin
  AContext.Items.AddOrSetValue(RequestKey, TValue.From<TObject>(ARequest));
end;

procedure ClearRequestOf(AContext: IHttpContext);
begin
  AContext.Items.Remove(RequestKey);
end;

constructor TApiRequestContext.Create(const APersistence: IInterface;
  const AToken, ACorrelationId: string);
begin
  inherited Create;
  if APersistence = nil then
    raise EArgumentNilException.Create('APersistence');
  FPersistence := APersistence;
  FToken := AToken;
  FCorrelationId := ACorrelationId;
  FPolicy := TIdentityPolicy.Create(FIdentity);
end;

destructor TApiRequestContext.Destroy;
begin
  // The log sink holds repositories that reference the persistence; release
  // it first so the persistence's last reference is the one below.
  FLog := nil;
  FPolicy := nil;
  FPersistence := nil;
  inherited;
end;

procedure TApiRequestContext.SignIn(const AIdentity: TIdentity);
begin
  FIdentity := AIdentity;
  FPolicy := TIdentityPolicy.Create(FIdentity);
end;

procedure TApiRequestContext.RequireIdentity;
begin
  if FIdentity.UserId = '' then
    raise EAuthentication.Create('Authentication required.');
end;

procedure TApiRequestContext.LogEvent(const ALevel, AEvent, AMessage: string);
begin
  if FLog = nil then
    Exit;
  try
    FLog.Write(ALevel, AEvent, AMessage);
  except
    // Diagnostics must never replace the response to the client.
  end;
end;

procedure TApiRequestContext.LogError(const AEvent, AMessage: string);
begin
  LogEvent('ERROR', AEvent, AMessage);
end;

end.
