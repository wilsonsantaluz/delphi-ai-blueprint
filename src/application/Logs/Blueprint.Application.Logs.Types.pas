unit Blueprint.Application.Logs.Types;

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Logs.SystemLog;

type
  TLogListResult = TPage<TSystemLog>;

implementation

end.
