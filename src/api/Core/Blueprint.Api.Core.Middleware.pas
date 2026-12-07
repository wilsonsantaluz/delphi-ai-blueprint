unit Blueprint.Api.Middleware;

// Outer HTTP middleware: assigns the request id, builds the per-request
// composition scope, authenticates the bearer token and maps unhandled
// exceptions to the stable error envelope.

interface

uses
  System.SysUtils,
  Dext.Web.Interfaces,
  Blueprint.Api.Scope;

type
  TApiScopeMiddleware = class(TInterfacedObject, IMiddleware)
  private
    FConnectionName: string;
  public
    constructor Create(const AConnectionName: string);
    procedure Invoke(AContext: IHttpContext; ANext: TRequestDelegate);
  end;

implementation

uses
  Blueprint.Api.Transport,
  Blueprint.Api.Errors;

constructor TApiScopeMiddleware.Create(const AConnectionName: string);
begin
  inherited Create;
  FConnectionName := AConnectionName;
end;

procedure TApiScopeMiddleware.Invoke(AContext: IHttpContext;
  ANext: TRequestDelegate);
var
  Scope: TApiScope;
  Token: string;
begin
  SetRequestId(AContext, CorrelationIdOf(AContext));
  AContext.Response.AddHeader('X-Request-Id', RequestIdOf(AContext));

  Scope := nil;
  try
    try
      Token := BearerTokenOf(AContext);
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

    Scope := TApiScope.Create(FConnectionName, Token, RequestIdOf(AContext));
    SetScopeOf(AContext, Scope);

    try
      if Token <> '' then
        Scope.Authenticate;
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
    if Scope <> nil then
    begin
      ClearScopeOf(AContext);
      Scope.Free;
    end;
  end;
end;

end.
