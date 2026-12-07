unit Blueprint.Api.Modules;

// API registration point: composes the per-request context. Every request
// owns one TRequestPersistence (one FireDAC connection, one transaction
// boundary, created on the worker thread that serves it), a diagnostic log
// sink and, when a bearer token is present, the identity resolved by the
// Identity feature. Feature use cases are composed by each feature's own
// Blueprint.Api.<Feature>.Module; adding a feature does not edit this unit.

interface

uses
  Blueprint.Api.Core.RequestContext;

type
  TApiComposition = class(TInterfacedObject, IApiRequestComposition)
  private
    FConnectionName: string;
  public
    constructor Create(const AConnectionName: string);
    // The caller owns the returned context.
    function CreateRequest(const AToken, ACorrelationId: string): TApiRequestContext;
    procedure Authenticate(const ARequest: TApiRequestContext);
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Api.Identity.Module,
  Blueprint.Api.Logs.Module;

constructor TApiComposition.Create(const AConnectionName: string);
begin
  inherited Create;
  if AConnectionName = '' then
    raise EArgumentException.Create('AConnectionName is required.');
  FConnectionName := AConnectionName;
end;

function TApiComposition.CreateRequest(const AToken,
  ACorrelationId: string): TApiRequestContext;
var
  Persistence: IInterface;
begin
  // The interface reference keeps the persistence alive until the context
  // takes its own reference; the context then holds the last one.
  Persistence := TRequestPersistence.Create(FConnectionName, '', ACorrelationId);
  Result := TApiRequestContext.Create(Persistence, AToken, ACorrelationId);
  try
    Result.Log := TLogsModule.RequestLog(Result);
  except
    Result.Free;
    raise;
  end;
end;

procedure TApiComposition.Authenticate(const ARequest: TApiRequestContext);
begin
  TIdentityModule.Authenticate(ARequest);
end;

end.
