unit Blueprint.Domain.Users.Account;

// A user account as stored: identity, login, activation, assigned roles and
// optimistic version. The password hash never travels in this record.

interface

type
  TAccount = record
    Id: string;
    Login: string;
    DisplayName: string;
    Active: Boolean;
    Version: Integer;
    RoleIds: TArray<string>;
  end;

implementation

end.
