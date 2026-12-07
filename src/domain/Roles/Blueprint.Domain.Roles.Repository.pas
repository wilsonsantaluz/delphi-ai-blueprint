unit Blueprint.Domain.Roles.Repository;

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Roles.Role;

type
  IRoleRepository = interface
    ['{CDBF6E17-9947-45D6-91ED-9ED01183EEFE}']
    function List(const AQuery: TPageQuery; out ATotal: Integer): TArray<TRole>;
    function Find(const AId: string; out AValue: TRole): Boolean;
    procedure Insert(const AValue: TRole);
    function Update(const AValue: TRole; const AExpected: Integer): Boolean;
    function Delete(const AId: string; const AExpected: Integer): Boolean;
  end;

implementation

end.
