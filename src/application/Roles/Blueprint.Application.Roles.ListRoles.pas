unit Blueprint.Application.Roles.ListRoles;

// Use case: page roles. Requires roles.manage.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Roles.Role,
  Blueprint.Domain.Roles.Repository,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions,
  Blueprint.Application.Roles.Types;

type
  TListRoles = class
  private
    FRoles: IRoleRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const ARoles: IRoleRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AQuery: TPageQuery): TRoleListResult;
  end;

implementation

uses
  System.SysUtils;

constructor TListRoles.Create(const ARoles: IRoleRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (ARoles = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRoles := ARoles;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TListRoles.Execute(const AQuery: TPageQuery): TRoleListResult;
var
  Items: TArray<TRole>;
  Total: Integer;
begin
  FPolicy.Require('roles.manage');
  AQuery.Validate;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      Items := FRoles.List(AQuery, Total);
    end);
  Result.Items := Items;
  Result.Total := Total;
end;

end.
