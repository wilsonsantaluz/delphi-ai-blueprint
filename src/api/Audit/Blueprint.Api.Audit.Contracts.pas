unit Blueprint.Api.Audit.Contracts;

// Wire contracts of the Audit endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Audit.Events,
  Blueprint.Application.Audit.Types;

type
  TEventResponse = record
    id: string;
    actor_id: string;
    action: string;
    entity_type: string;
    entity_id: string;
    correlation_id: string;
    occurred_at: string;
  end;

  TEventPage = record
    items: TArray<TEventResponse>;
    total: Integer;
    page: Integer;
    page_size: Integer;
    sort: string;
  end;

function EventOf(const AValue: TAuditEvent): TEventResponse;
function EventPageOf(const AValue: TAuditListResult;
  const AQuery: TPageQuery): TEventPage;

implementation

function EventOf(const AValue: TAuditEvent): TEventResponse;
begin
  Result.id := AValue.Id;
  Result.actor_id := AValue.ActorId;
  Result.action := AValue.Action;
  Result.entity_type := AValue.EntityType;
  Result.entity_id := AValue.EntityId;
  Result.correlation_id := AValue.CorrelationId;
  Result.occurred_at := AValue.OccurredAt;
end;

function EventPageOf(const AValue: TAuditListResult;
  const AQuery: TPageQuery): TEventPage;
var
  I: Integer;
begin
  SetLength(Result.items, Length(AValue.Items));
  for I := 0 to High(AValue.Items) do
    Result.items[I] := EventOf(AValue.Items[I]);
  Result.total := AValue.Total;
  Result.page := AQuery.Page;
  Result.page_size := AQuery.PageSize;
  Result.sort := AQuery.Sort;
end;

end.
