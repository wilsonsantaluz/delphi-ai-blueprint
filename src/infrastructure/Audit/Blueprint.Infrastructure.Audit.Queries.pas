unit Blueprint.Infrastructure.Audit.Queries;

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Audit.Events,
  Blueprint.Infrastructure.Core.Repository;

type
  TAuditEventQueries = class(TSqlRepository, IAuditEventQueries)
  public
    function List(const Q: TPageQuery; out Total: Integer): TArray<TAuditEvent>;
  end;

implementation

uses
  System.Generics.Collections,
  System.DateUtils,
  FireDAC.Comp.Client;

function TAuditEventQueries.List(const Q: TPageQuery; out Total: Integer): TArray<TAuditEvent>;
var Data: TFDQuery; Items: TList<TAuditEvent>; Item: TAuditEvent;
begin
  Data := Page('AUDIT_EVENTS', 'ACTION_CODE', 'EVENT_ID',
    ['ACTION=ACTION_CODE', 'ACTOR_ID', 'ENTITY_TYPE', 'CORRELATION_ID',
     'OCCURRED_AT'], Q, Total);
  Items := TList<TAuditEvent>.Create;
  try while not Data.Eof do begin
    Item.Id := Data.FieldByName('EVENT_ID').AsString; Item.ActorId := Data.FieldByName('ACTOR_ID').AsString;
    Item.Action := Data.FieldByName('ACTION_CODE').AsString; Item.EntityType := Data.FieldByName('ENTITY_TYPE').AsString;
    Item.EntityId := Data.FieldByName('ENTITY_ID').AsString; Item.CorrelationId := Data.FieldByName('CORRELATION_ID').AsString;
    Item.OccurredAt := DateToISO8601(Data.FieldByName('OCCURRED_AT').AsDateTime, True);
    Items.Add(Item); Data.Next;
  end; Result := Items.ToArray
  finally Items.Free; Data.Free end;
end;

end.
