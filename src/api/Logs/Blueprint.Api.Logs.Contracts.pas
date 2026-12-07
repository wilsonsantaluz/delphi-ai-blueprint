unit Blueprint.Api.Logs.Contracts;

// Wire contracts of the Logs endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Logs.SystemLog,
  Blueprint.Application.Logs.Types;

type
  TLogResponse = record
    id: string;
    level: string;
    event_name: string;
    message: string;
    correlation_id: string;
    occurred_at: string;
  end;

  TLogPage = record
    items: TArray<TLogResponse>;
    total: Integer;
    page: Integer;
    page_size: Integer;
    sort: string;
  end;

function LogOf(const AValue: TSystemLog): TLogResponse;
function LogPageOf(const AValue: TLogListResult;
  const AQuery: TPageQuery): TLogPage;

implementation

function LogOf(const AValue: TSystemLog): TLogResponse;
begin
  Result.id := AValue.Id;
  Result.level := AValue.Level;
  Result.event_name := AValue.EventName;
  Result.message := AValue.MessageText;
  Result.correlation_id := AValue.CorrelationId;
  Result.occurred_at := AValue.OccurredAt;
end;

function LogPageOf(const AValue: TLogListResult;
  const AQuery: TPageQuery): TLogPage;
var
  I: Integer;
begin
  SetLength(Result.items, Length(AValue.Items));
  for I := 0 to High(AValue.Items) do
    Result.items[I] := LogOf(AValue.Items[I]);
  Result.total := AValue.Total;
  Result.page := AQuery.Page;
  Result.page_size := AQuery.PageSize;
  Result.sort := AQuery.Sort;
end;

end.
