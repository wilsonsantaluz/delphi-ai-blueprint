unit Blueprint.Application.Audit.Types;

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Audit.Events;

type
  TAuditListResult = TPage<TAuditEvent>;

implementation

end.
