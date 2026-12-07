unit Blueprint.Application.Core.Authorization;

// Application-level permission gate. It carries the identity resolved by the
// transport and raises the domain exceptions that the API layer maps to 401
// and 403. No HTTP concept lives here.

interface

uses
  Blueprint.Domain.Core.Identity;

type
  IIdentityPolicy = interface
    ['{2B5E2C6A-8A6C-4B5F-9B0E-6D1C7F4A3E21}']
    function UserId: string;
    function IsAuthenticated: Boolean;
    procedure Require(const APermission: string);
  end;

  TIdentityPolicy = class(TInterfacedObject, IIdentityPolicy)
  private
    FIdentity: TIdentity;
  public
    constructor Create(const AIdentity: TIdentity);
    function UserId: string;
    function IsAuthenticated: Boolean;
    procedure Require(const APermission: string);
  end;

implementation

uses
  Blueprint.Domain.Core.Errors;

constructor TIdentityPolicy.Create(const AIdentity: TIdentity);
begin
  inherited Create;
  FIdentity := AIdentity;
end;

function TIdentityPolicy.UserId: string;
begin
  Result := FIdentity.UserId;
end;

function TIdentityPolicy.IsAuthenticated: Boolean;
begin
  Result := FIdentity.UserId <> '';
end;

procedure TIdentityPolicy.Require(const APermission: string);
var
  Permission: string;
begin
  if FIdentity.UserId = '' then
    raise EAuthentication.Create('Authentication required.');
  for Permission in FIdentity.Permissions do
    if Permission = APermission then
      Exit;
  raise EPermissionDenied.Create('Permission denied.');
end;

end.
