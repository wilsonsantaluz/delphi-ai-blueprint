unit Blueprint.Domain.Dashboard.Counts;

// The dashboard's own read port: aggregate counts computed by one query, never
// through the repositories of the counted features.

interface

type
  TDashboardCounts = record
    Customers: Integer;
    Users: Integer;
    Roles: Integer;
    AuditEvents: Integer;
  end;

  IDashboardQueries = interface
    ['{7D41E0A9-2B6C-4F3E-8A15-C0D9B2E7F468}']
    function Counts: TDashboardCounts;
  end;

implementation

end.
