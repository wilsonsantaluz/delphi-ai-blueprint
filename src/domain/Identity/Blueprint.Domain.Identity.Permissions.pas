unit Blueprint.Domain.Identity.Permissions;

// Registration point: the catalog of every permission code a role may grant.
// Each feature owns its codes (used literally by its use cases); adding a
// feature with new permissions adds them here.

interface

function PermissionCatalog: TArray<string>;
function IsKnownPermission(const ACode: string): Boolean;

implementation

function PermissionCatalog: TArray<string>;
begin
  Result := [
    'customers.read', 'customers.write', 'customers.delete',
    'users.manage',
    'roles.manage',
    'audit.read',
    'logs.read',
    'dashboard.read'];
end;

function IsKnownPermission(const ACode: string): Boolean;
var
  Code: string;
begin
  for Code in PermissionCatalog do
    if Code = ACode then
      Exit(True);
  Result := False;
end;

end.
