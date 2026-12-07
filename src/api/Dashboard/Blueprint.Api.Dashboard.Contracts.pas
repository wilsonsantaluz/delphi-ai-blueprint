unit Blueprint.Api.Dashboard.Contracts;

// Wire contracts of the Dashboard endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Application.Dashboard.Types;

type
  TDashboardResponse = record
    customers: Integer;
    users: Integer;
    roles: Integer;
    audit_events: Integer;
  end;

function DashboardOf(const AValue: TDashboardResult): TDashboardResponse;

implementation

function DashboardOf(const AValue: TDashboardResult): TDashboardResponse;
begin
  Result.customers := AValue.Customers;
  Result.users := AValue.Users;
  Result.roles := AValue.Roles;
  Result.audit_events := AValue.AuditEvents;
end;

end.
