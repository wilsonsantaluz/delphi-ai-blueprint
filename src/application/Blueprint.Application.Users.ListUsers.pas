unit Blueprint.Application.Users.ListUsers;

// Use case: page administrator accounts. Requires users.manage.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.Users.Types;

type
  TListUsers = class
  private
    FAccounts: IAccountRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const AAccounts: IAccountRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AQuery: TPageQuery): TUserListResult;
  end;

implementation

uses
  System.SysUtils;

constructor TListUsers.Create(const AAccounts: IAccountRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (AAccounts = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FAccounts := AAccounts;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TListUsers.Execute(const AQuery: TPageQuery): TUserListResult;
var
  Items: TArray<TAccountDto>;
  Total: Integer;
begin
  FPolicy.Require('users.manage');
  AQuery.Validate;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      Items := FAccounts.List(AQuery, Total);
    end);
  Result.Items := Items;
  Result.Total := Total;
end;

end.
