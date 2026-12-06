unit Blueprint.Desktop.Customers.Controller;

// Browse and edit state for the Customers screen. The view forwards events and
// renders typed results; all HTTP calls and validation live here.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Api;

type
  TCustomersController = class
  private
    FApi: TBlueprintApiClient;
    FEditingId: string;
    FEditingVersion: Integer;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TCustomerRow>; out ATotal: Integer);
    function Validate(const AName, AEmail: string; out AError: string): Boolean;
    procedure BeginNew;
    procedure BeginEdit(const ARow: TCustomerRow);
    procedure EndEdit;
    function IsNew: Boolean;
    function Save(const AName, AEmail: string): TCustomerRow;
    procedure Remove(const ARow: TCustomerRow);
    property EditingId: string read FEditingId;
    property EditingVersion: Integer read FEditingVersion;
  end;

implementation

constructor TCustomersController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

procedure TCustomersController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TCustomerRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListCustomers(ASearch, ASort, APage, APageSize, ATotal);
end;

function TCustomersController.Validate(const AName, AEmail: string;
  out AError: string): Boolean;
begin
  AError := '';
  if Trim(AName) = '' then
  begin
    AError := 'Customer name is required.';
    Exit(False);
  end;
  if (Trim(AEmail) <> '') and (Pos('@', AEmail) = 0) then
  begin
    AError := 'Enter a valid e-mail address.';
    Exit(False);
  end;
  Result := True;
end;

procedure TCustomersController.BeginNew;
begin
  FEditingId := '';
  FEditingVersion := 0;
end;

procedure TCustomersController.BeginEdit(const ARow: TCustomerRow);
begin
  FEditingId := ARow.Id;
  FEditingVersion := ARow.Version;
end;

procedure TCustomersController.EndEdit;
begin
  FEditingId := '';
  FEditingVersion := 0;
end;

function TCustomersController.IsNew: Boolean;
begin
  Result := FEditingId = '';
end;

function TCustomersController.Save(const AName, AEmail: string): TCustomerRow;
begin
  if IsNew then
    Result := FApi.CreateCustomer(Trim(AName), Trim(AEmail))
  else
    Result := FApi.UpdateCustomer(FEditingId, Trim(AName), Trim(AEmail),
      FEditingVersion);
end;

procedure TCustomersController.Remove(const ARow: TCustomerRow);
begin
  FApi.DeleteCustomer(ARow.Id, ARow.Version);
end;

end.
