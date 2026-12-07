unit Blueprint.Api.Users.Contracts;

// Wire contracts of the Users endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Users.Account,
  Blueprint.Application.Users.Types;

type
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

function AccountOfDto(const AValue: TAccount): TAccountResponse;
function AccountPageOf(const AValue: TUserListResult;
  const AQuery: TPageQuery): TAccountPage;

implementation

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

end.
