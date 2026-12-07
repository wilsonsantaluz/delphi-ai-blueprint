unit Blueprint.Infrastructure.Logs.Repository;

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Logs.SystemLog,
  Blueprint.Infrastructure.Core.Repository;

type
  TSystemLogRepository = class(TSqlRepository, ISystemLogRepository)
  public
    procedure Write(const Level, EventName, MessageText: string);
    function List(const Q: TPageQuery; out Total: Integer): TArray<TSystemLog>;
  end;

implementation

uses
  System.Generics.Collections,
  System.DateUtils,
  FireDAC.Comp.Client,
  FireDAC.Stan.Param;

procedure TSystemLogRepository.Write(const Level, EventName, MessageText: string);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO SYSTEM_LOGS (EVENT_ID, LEVEL_CODE, EVENT_NAME, MESSAGE_TEXT, CORRELATION_ID) VALUES (:id, :level, :event, :message, :correlation)');
  try Q.ParamByName('id').AsString := FSession.NewId; Q.ParamByName('level').AsString := Level;
    Q.ParamByName('event').AsString := Copy(EventName, 1, 120); Q.ParamByName('message').AsString := Copy(MessageText, 1, 1024);
    Q.ParamByName('correlation').AsString := FSession.CorrelationId; Q.ExecSQL
  finally Q.Free end;
end;
function TSystemLogRepository.List(const Q: TPageQuery; out Total: Integer): TArray<TSystemLog>;
var Data: TFDQuery; Items: TList<TSystemLog>; Item: TSystemLog;
begin
  Data := Page('SYSTEM_LOGS', 'EVENT_NAME', 'EVENT_ID',
    ['LEVEL=LEVEL_CODE', 'EVENT_NAME', 'MESSAGE=MESSAGE_TEXT',
     'CORRELATION_ID', 'OCCURRED_AT'], Q, Total);
  Items := TList<TSystemLog>.Create;
  try while not Data.Eof do begin
    Item.Id := Data.FieldByName('EVENT_ID').AsString; Item.Level := Data.FieldByName('LEVEL_CODE').AsString;
    Item.EventName := Data.FieldByName('EVENT_NAME').AsString; Item.MessageText := Data.FieldByName('MESSAGE_TEXT').AsString;
    Item.CorrelationId := Data.FieldByName('CORRELATION_ID').AsString;
    Item.OccurredAt := DateToISO8601(Data.FieldByName('OCCURRED_AT').AsDateTime, True);
    Items.Add(Item); Data.Next;
  end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;

end.
