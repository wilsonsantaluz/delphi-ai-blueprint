unit Blueprint.Application.Observability.Types;

// Transport-neutral results for the audit, log and dashboard read use cases.

interface

uses
  Blueprint.Domain.Management;

type
  TAuditListResult = record
    Items: TArray<TEventDto>;
    Total: Integer;
  end;

  TLogListResult = record
    Items: TArray<TLogDto>;
    Total: Integer;
  end;

  TDashboardResult = record
    Customers: Integer;
    Users: Integer;
    Roles: Integer;
    AuditEvents: Integer;
  end;

implementation

end.
