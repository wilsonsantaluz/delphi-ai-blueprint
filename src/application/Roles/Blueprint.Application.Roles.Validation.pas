unit Blueprint.Application.Roles.Validation;

// Shared role input validation: required fields, field limits and the fixed
// permission whitelist.

interface

uses
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Identity.Permissions;

procedure ValidateRole(const AValue: TRole);

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors;

procedure ValidateRole(const AValue: TRole);
var
  Permission, Allowed: string;
  Found: Boolean;
begin
  if (Trim(AValue.Code) = '') or (Length(AValue.Code) > 80) or
     (Trim(AValue.DisplayName) = '') or (Length(AValue.DisplayName) > 120) then
    raise EDomainValidation.Create('Role code and display name are required.');
  for Permission in AValue.Permissions do
  begin
    Found := False;
    for Allowed in PermissionCatalog do
      if Permission = Allowed then
        Found := True;
    if not Found then
      raise EDomainValidation.Create('Unknown permission.');
  end;
end;

end.
