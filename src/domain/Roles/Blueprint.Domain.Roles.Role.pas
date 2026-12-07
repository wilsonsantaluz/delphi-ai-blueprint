unit Blueprint.Domain.Roles.Role;

// A role: a named set of permission codes with an optimistic version.

interface

type
  TRole = record
    Id: string;
    Code: string;
    DisplayName: string;
    Version: Integer;
    Permissions: TArray<string>;
  end;

implementation

end.
