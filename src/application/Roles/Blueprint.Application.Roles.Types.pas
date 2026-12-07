unit Blueprint.Application.Roles.Types;

// Transport-neutral inputs and results for the role-management use cases.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Roles.Role;

type
  TRoleListResult = TPage<TRole>;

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

function RoleOf(const AInput: TCreateRoleInput): TRole; overload;
function RoleOf(const AInput: TUpdateRoleInput): TRole; overload;

implementation

function RoleOf(const AInput: TCreateRoleInput): TRole; overload;
begin
  Result.Id := '';
  Result.Code := AInput.Code;
  Result.DisplayName := AInput.DisplayName;
  Result.Version := 0;
  Result.Permissions := AInput.Permissions;
end;

function RoleOf(const AInput: TUpdateRoleInput): TRole; overload;
begin
  Result.Id := AInput.Id;
  Result.Code := AInput.Code;
  Result.DisplayName := AInput.DisplayName;
  Result.Version := 0;
  Result.Permissions := AInput.Permissions;
end;

end.
