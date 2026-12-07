unit Blueprint.Api.Core.Middleware;

// Outer HTTP middleware: assigns the request id, asks the composition for the
// per-request context, authenticates the bearer token and maps unhandled
// exceptions to the stable error envelope. It names no feature.

interface

uses
  System.SysUtils,
  Dext.Web.Interfaces,
  Blueprint.Api.Core.RequestContext;

type
  TApiRequestMiddleware = class(TInterfacedObject, IMiddleware)
  private
    FComposition: IApiRequestComposition;
  public
    constructor Create(const AComposition: IApiRequestComposition);
    procedure Invoke(AContext: IHttpContext; ANext: TRequestDelegate);
  end;

implementation

uses
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.Errors;

constructor TApiRequestMiddleware.Create(const AComposition: IApiRequestComposition);
begin
  inherited Create;
  if AComposition = nil then
    raise EArgumentNilException.Create('AComposition');
  FComposition := AComposition;
end;

procedure TApiRequestMiddleware.Invoke(AContext: IHttpContext;
  ANext: TRequestDelegate);
var
  Request: TApiRequestContext;
  Token: string;
begin
  SetRequestId(AContext, CorrelationIdOf(AContext));
  AContext.Response.AddHeader('X-Request-Id', RequestIdOf(AContext));

  Request := nil;
  try
    try
      Token := BearerTokenOf(AContext);
      Request := FComposition.CreateRequest(Token, RequestIdOf(AContext));
    except
      on E: Exception do
      begin
        try
          WriteApiError(AContext, E);
        except
          // Never mask the original failure.
        end;
        Exit;
      end;
    end;

    SetRequestOf(AContext, Request);
    try
      if Token <> '' then
        FComposition.Authenticate(Request);
      ANext(AContext);
    except
      on E: Exception do
        try
          WriteApiError(AContext, E);
        except
          // Never mask the original failure.
        end;
    end;
  finally
    if Request <> nil then
    begin
      ClearRequestOf(AContext);
      Request.Free;
    end;
  end;
end;

end.
