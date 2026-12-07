unit Blueprint.Api.Roles.Contracts;

// Wire contracts of the Roles endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Roles.Role,
  Blueprint.Application.Roles.Types;

type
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

function RoleOfDto(const AValue: TRole): TRoleResponse;
function RolePageOf(const AValue: TRoleListResult;
  const AQuery: TPageQuery): TRolePage;

implementation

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

end.
