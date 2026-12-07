unit Blueprint.Application.Users.Validation;

// Shared account input validation used by CreateUser and UpdateUser. Roles are
// verified through the repository port, never through infrastructure types.

interface

uses
  Blueprint.Domain.Users.Account,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Roles.Repository;

procedure ValidateAccount(const ARoles: IRoleRepository; const AValue: TAccount);

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors;

procedure ValidateAccount(const ARoles: IRoleRepository; const AValue: TAccount);
var
  Role: TRole;
  Id: string;
begin
  if (Trim(AValue.Login) = '') or (Length(AValue.Login) > 100) or
     (Trim(AValue.DisplayName) = '') or (Length(AValue.DisplayName) > 120) then
    raise EDomainValidation.Create('Login and display name are required and must fit their limits.');
  for Id in AValue.RoleIds do
    if not ARoles.Find(Id, Role) then
      raise EDomainValidation.Create('Unknown role.');
end;

end.
