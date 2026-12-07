unit Blueprint.Domain.Users.Repository;

// Persistence port of the Users feature. Credentials and Permissions serve the
// Identity feature (login), which is the only allowed consumer outside Users.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Users.Account;

type
  IAccountRepository = interface
    ['{6B080279-732D-4139-86C3-D745D6D9A9F1}']
    function List(const AQuery: TPageQuery; out ATotal: Integer): TArray<TAccount>;
    function Find(const AId: string; out AValue: TAccount): Boolean;
    function Credentials(const ALogin: string; out AAccount: TAccount;
      out AHash: string): Boolean;
    procedure Insert(const AValue: TAccount; const AHash: string);
    function Update(const AValue: TAccount; const AHash: string;
      const AExpected: Integer): Boolean;
    function Delete(const AId: string; const AExpected: Integer): Boolean;
    function Count: Integer;
    function Permissions(const AUserId: string): TArray<string>;
  end;

implementation

end.
