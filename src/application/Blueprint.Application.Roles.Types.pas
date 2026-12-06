unit Blueprint.Application.Roles.Types;

// Transport-neutral inputs and results for the role-management use cases.

interface

uses
  Blueprint.Domain.Management;

type
  TRoleListResult = record
    Items: TArray<TRoleDto>;
    Total: Integer;
  end;

  TCreateRoleInput = record
    Code: string;
    DisplayName: string;
    Permissions: TArray<string>;
  end;

  TUpdateRoleInput = record
    Id: string;
    Code: string;
    DisplayName: string;
    Permissions: TArray<string>;
    ExpectedVersion: Integer;
  end;

  TDeleteRoleInput = record
    Id: string;
    ExpectedVersion: Integer;
  end;

function RoleOf(const AInput: TCreateRoleInput): TRoleDto; overload;
function RoleOf(const AInput: TUpdateRoleInput): TRoleDto; overload;

implementation

function RoleOf(const AInput: TCreateRoleInput): TRoleDto; overload;
begin
  Result.Id := '';
  Result.Code := AInput.Code;
  Result.DisplayName := AInput.DisplayName;
  Result.Version := 0;
  Result.Permissions := AInput.Permissions;
end;

function RoleOf(const AInput: TUpdateRoleInput): TRoleDto; overload;
begin
  Result.Id := AInput.Id;
  Result.Code := AInput.Code;
  Result.DisplayName := AInput.DisplayName;
  Result.Version := 0;
  Result.Permissions := AInput.Permissions;
end;

end.
