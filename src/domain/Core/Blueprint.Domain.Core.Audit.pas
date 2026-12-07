unit Blueprint.Domain.Core.Audit;

// Business audit trail written inside the use case's transaction. The actor
// and correlation id come from the request, never from the caller of Append.
// Never put credentials or secrets in an audit entry.

interface

type
  IAuditWriter = interface
    ['{E18A86CC-4C41-4B44-92CE-4B76656C0737}']
    procedure Append(const AAction, AEntityType, AEntityId: string);
  end;

implementation

end.
