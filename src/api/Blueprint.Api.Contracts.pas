unit Blueprint.Api.Contracts;

// Wire contracts for the public REST API. Field names are lowercase on
// purpose: Dext serializes public record fields with their exact identifier,
// so these records define the JSON document shape. They never contain storage
// or domain behavior.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Core.Identity,
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Identity.Permissions,
  Blueprint.Domain.Audit.Events,
  Blueprint.Domain.Logs.SystemLog,
  Blueprint.Application.Audit.Types,
  Blueprint.Application.Logs.Types,
  Blueprint.Application.Dashboard.Types,
  Blueprint.Application.Identity.Types,
  Blueprint.Application.Customers.Types,
  Blueprint.Application.Users.Types,
  Blueprint.Application.Roles.Types,
  Blueprint.Application.Preferences.Types;

type
  THealthResponse = record
    status: string;
  end;

  TErrorBody = record
    code: string;
    message: string;
  end;

  TErrorResponse = record
    error: TErrorBody;
  end;

  TErrorEnvelope = record
    error: TErrorBody;
    request_id: string;
  end;

  TCustomerResponse = record
    id: string;
    name: string;
    email: string;
    version: Integer;
  end;

  TCustomerPage = record
    items: TArray<TCustomerResponse>;
    total: Integer;
    page: Integer;
    page_size: Integer;
    sort: string;
  end;

  TAccountResponse = record
    id: string;
    login: string;
    display_name: string;
    active: Boolean;
    version: Integer;
    role_ids: TArray<string>;
  end;

  TAccountPage = record
    items: TArray<TAccountResponse>;
    total: Integer;
    page: Integer;
    page_size: Integer;
    sort: string;
  end;

  TRoleResponse = record
    id: string;
    code: string;
    display_name: string;
    version: Integer;
    permissions: TArray<string>;
  end;

  TRolePage = record
    items: TArray<TRoleResponse>;
    total: Integer;
    page: Integer;
    page_size: Integer;
    sort: string;
  end;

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

  TDashboardResponse = record
    customers: Integer;
    users: Integer;
    roles: Integer;
    audit_events: Integer;
  end;

  TPreferencesResponse = record
    theme_mode: string;
    palette: string;
  end;

  TIdentityResponse = record
    id: string;
    display_name: string;
    permissions: TArray<string>;
  end;

  TSessionResponse = record
    token: string;
    expires_at: string;
    user: TIdentityResponse;
  end;

  TPermissionsResponse = record
    permissions: TArray<string>;
  end;

function CustomerOf(const AValue: TCustomerResult): TCustomerResponse;
function CustomerPageOf(const AValue: TCustomerListResult;
  const AQuery: TPageQuery): TCustomerPage;
function AccountOfDto(const AValue: TAccount): TAccountResponse;
function AccountPageOf(const AValue: TUserListResult;
  const AQuery: TPageQuery): TAccountPage;
function RoleOfDto(const AValue: TRole): TRoleResponse;
function RolePageOf(const AValue: TRoleListResult;
  const AQuery: TPageQuery): TRolePage;
function EventOf(const AValue: TAuditEvent): TEventResponse;
function EventPageOf(const AValue: TAuditListResult;
  const AQuery: TPageQuery): TEventPage;
function LogOf(const AValue: TSystemLog): TLogResponse;
function LogPageOf(const AValue: TLogListResult;
  const AQuery: TPageQuery): TLogPage;
function DashboardOf(const AValue: TDashboardResult): TDashboardResponse;
function PreferencesOf(const AValue: TPreferencesResult): TPreferencesResponse;
function IdentityOf(const AValue: TIdentity): TIdentityResponse;
function SessionOf(const AValue: TLoginResult): TSessionResponse;
function PermissionsResponseOf: TPermissionsResponse;

implementation

uses
  System.DateUtils;

function CustomerOf(const AValue: TCustomerResult): TCustomerResponse;
begin
  Result.id := AValue.Id;
  Result.name := AValue.Name;
  Result.email := AValue.Email;
  Result.version := AValue.Version;
end;

function CustomerPageOf(const AValue: TCustomerListResult;
  const AQuery: TPageQuery): TCustomerPage;
var
  I: Integer;
begin
  SetLength(Result.items, Length(AValue.Items));
  for I := 0 to High(AValue.Items) do
    Result.items[I] := CustomerOf(AValue.Items[I]);
  Result.total := AValue.Total;
  Result.page := AQuery.Page;
  Result.page_size := AQuery.PageSize;
  Result.sort := AQuery.Sort;
end;

function AccountOfDto(const AValue: TAccount): TAccountResponse;
begin
  Result.id := AValue.Id;
  Result.login := AValue.Login;
  Result.display_name := AValue.DisplayName;
  Result.active := AValue.Active;
  Result.version := AValue.Version;
  Result.role_ids := AValue.RoleIds;
end;

function AccountPageOf(const AValue: TUserListResult;
  const AQuery: TPageQuery): TAccountPage;
var
  I: Integer;
begin
  SetLength(Result.items, Length(AValue.Items));
  for I := 0 to High(AValue.Items) do
    Result.items[I] := AccountOfDto(AValue.Items[I]);
  Result.total := AValue.Total;
  Result.page := AQuery.Page;
  Result.page_size := AQuery.PageSize;
  Result.sort := AQuery.Sort;
end;

function RoleOfDto(const AValue: TRole): TRoleResponse;
begin
  Result.id := AValue.Id;
  Result.code := AValue.Code;
  Result.display_name := AValue.DisplayName;
  Result.version := AValue.Version;
  Result.permissions := AValue.Permissions;
end;

function RolePageOf(const AValue: TRoleListResult;
  const AQuery: TPageQuery): TRolePage;
var
  I: Integer;
begin
  SetLength(Result.items, Length(AValue.Items));
  for I := 0 to High(AValue.Items) do
    Result.items[I] := RoleOfDto(AValue.Items[I]);
  Result.total := AValue.Total;
  Result.page := AQuery.Page;
  Result.page_size := AQuery.PageSize;
  Result.sort := AQuery.Sort;
end;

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

function DashboardOf(const AValue: TDashboardResult): TDashboardResponse;
begin
  Result.customers := AValue.Customers;
  Result.users := AValue.Users;
  Result.roles := AValue.Roles;
  Result.audit_events := AValue.AuditEvents;
end;

function PreferencesOf(const AValue: TPreferencesResult): TPreferencesResponse;
begin
  Result.theme_mode := AValue.ThemeMode;
  Result.palette := AValue.Palette;
end;

function IdentityOf(const AValue: TIdentity): TIdentityResponse;
begin
  Result.id := AValue.UserId;
  Result.display_name := AValue.DisplayName;
  Result.permissions := AValue.Permissions;
end;

function SessionOf(const AValue: TLoginResult): TSessionResponse;
begin
  Result.token := AValue.Token;
  Result.expires_at := DateToISO8601(AValue.ExpiresAt, True);
  Result.user := IdentityOf(AValue.Identity);
end;

function PermissionsResponseOf: TPermissionsResponse;
begin
  Result.permissions := PermissionCatalog;
end;

end.
