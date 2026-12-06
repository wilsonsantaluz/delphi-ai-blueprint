unit Blueprint.Desktop.Navigation;

interface

type
  // Presentation-only state: no HTTP, SQL or domain rule lives here.
  TBlueprintNavigationController = class
  private
    FSelectedPage: Integer;
  public
    constructor Create;
    function SelectPage(const AIndex: Integer): string;
    function CurrentIcon: string;
    property SelectedPage: Integer read FSelectedPage;
  end;

implementation

uses System.SysUtils;

constructor TBlueprintNavigationController.Create;
begin
  inherited Create;
  FSelectedPage := 0;
end;

function TBlueprintNavigationController.SelectPage(const AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex > 6) then
    raise EArgumentOutOfRangeException.Create('Unknown blueprint page.');
  FSelectedPage := AIndex;
  case AIndex of
    0: Result := 'Dashboard';
    1: Result := 'Customers';
    2: Result := 'Users';
    3: Result := 'Roles and permissions';
    4: Result := 'Audit';
    5: Result := 'System logs';
    6: Result := 'Settings';
  else
    Result := 'Dashboard';
  end;
end;

function TBlueprintNavigationController.CurrentIcon: string;
begin
  case FSelectedPage of
    0: Result := 'dashboard';
    1: Result := 'users';
    2: Result := 'user';
    3: Result := 'shield';
    4: Result := 'list';
    5: Result := 'bolt';
    6: Result := 'settings';
  else
    Result := 'dashboard';
  end;
end;

end.
