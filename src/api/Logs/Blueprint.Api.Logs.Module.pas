unit Blueprint.Api.Logs.Module;

// Composition of the Logs use case and of the request's diagnostic log sink
// (registration point: may name infrastructure).

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Logs.ListSystemLogs;

type
  TLogsModule = class sealed
  public
    // The caller frees the returned use case.
    class function ListSystemLogs(const ARequest: TApiRequestContext): TListSystemLogs; static;
    // Reference counted; the request context keeps it in its Log property.
    class function RequestLog(const ARequest: TApiRequestContext): IRequestLog; static;
  end;

implementation

uses
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Logs.SystemLog,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Logs.Repository;

type
  // Writes one technical log row in its own transaction; never raises.
  TSystemLogSink = class(TInterfacedObject, IRequestLog)
  private
    FLogs: ISystemLogRepository;
    FUnitOfWork: IUnitOfWork;
  public
    constructor Create(const ALogs: ISystemLogRepository;
      const AUnitOfWork: IUnitOfWork);
    procedure Write(const ALevel, AEvent, AMessage: string);
  end;

constructor TSystemLogSink.Create(const ALogs: ISystemLogRepository;
  const AUnitOfWork: IUnitOfWork);
begin
  inherited Create;
  FLogs := ALogs;
  FUnitOfWork := AUnitOfWork;
end;

procedure TSystemLogSink.Write(const ALevel, AEvent, AMessage: string);
begin
  try
    FUnitOfWork.BeginTransaction;
    try
      FLogs.Write(ALevel, AEvent, AMessage);
      FUnitOfWork.Commit;
    except
      FUnitOfWork.Rollback;
    end;
  except
    // Diagnostics must never replace the response to the client.
  end;
end;

class function TLogsModule.ListSystemLogs(
  const ARequest: TApiRequestContext): TListSystemLogs;
var
  Data: TRequestPersistence;
  Logs: ISystemLogRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Logs := TSystemLogRepository.Create(Data);
  Result := TListSystemLogs.Create(Logs, Data, ARequest.Policy);
end;

class function TLogsModule.RequestLog(
  const ARequest: TApiRequestContext): IRequestLog;
var
  Data: TRequestPersistence;
  Logs: ISystemLogRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Logs := TSystemLogRepository.Create(Data);
  Result := TSystemLogSink.Create(Logs, Data);
end;

end.
