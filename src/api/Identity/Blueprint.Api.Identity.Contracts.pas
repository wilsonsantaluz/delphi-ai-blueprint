unit Blueprint.Api.Identity.Contracts;

// Wire contracts of the Identity endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Domain.Core.Identity,
  Blueprint.Application.Identity.Types;

type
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

function IdentityOf(const AValue: TIdentity): TIdentityResponse;
function SessionOf(const AValue: TLoginResult): TSessionResponse;
function PermissionsResponseOf: TPermissionsResponse;

implementation

uses
  System.DateUtils,
  Blueprint.Domain.Identity.Permissions;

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
