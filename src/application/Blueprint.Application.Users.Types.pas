unit Blueprint.Application.Users.Types;

// Transport-neutral inputs and results for the user-management use cases.

interface

uses
  Blueprint.Domain.Management;

type
  TUserListResult = record
    Items: TArray<TAccountDto>;
    Total: Integer;
  end;

  TCreateUserInput = record
    Login: string;
    DisplayName: string;
    Active: Boolean;
    RoleIds: TArray<string>;
    Password: string;
  end;

  TUpdateUserInput = record
    Id: string;
    Login: string;
    DisplayName: string;
    Active: Boolean;
    RoleIds: TArray<string>;
    Password: string;
    ExpectedVersion: Integer;
  end;

  TDeleteUserInput = record
    Id: string;
    ExpectedVersion: Integer;
  end;

function AccountOf(const AInput: TCreateUserInput): TAccountDto; overload;
function AccountOf(const AInput: TUpdateUserInput): TAccountDto; overload;

implementation

function AccountOf(const AInput: TCreateUserInput): TAccountDto; overload;
begin
  Result.Id := '';
  Result.Login := AInput.Login;
  Result.DisplayName := AInput.DisplayName;
  Result.Active := AInput.Active;
  Result.Version := 0;
  Result.RoleIds := AInput.RoleIds;
end;

function AccountOf(const AInput: TUpdateUserInput): TAccountDto; overload;
begin
  Result.Id := AInput.Id;
  Result.Login := AInput.Login;
  Result.DisplayName := AInput.DisplayName;
  Result.Active := AInput.Active;
  Result.Version := 0;
  Result.RoleIds := AInput.RoleIds;
end;

end.
