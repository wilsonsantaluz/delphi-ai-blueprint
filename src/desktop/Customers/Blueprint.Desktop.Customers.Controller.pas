unit Blueprint.Desktop.Customers.Controller;

// Browse and edit state for the Customers screen. The view forwards events and
// renders typed results; API calls go through ICustomersGateway, so the
// controller is testable with a fake gateway and no HTTP.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Customers.Gateway;

type
  TCustomersController = class
  private
    FGateway: ICustomersGateway;
    FEditingId: string;
    FEditingVersion: Integer;
  public
    constructor Create(const AGateway: ICustomersGateway);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TCustomerRow>;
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

constructor TCustomersController.Create(const AGateway: ICustomersGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Customers gateway is required.');
  FGateway := AGateway;
end;

function TCustomersController.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TCustomerRow>;
begin
  Result := FGateway.List(ARequest, ATotal);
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
  BeginNew;
end;

function TCustomersController.IsNew: Boolean;
begin
  Result := FEditingId = '';
end;

function TCustomersController.Save(const AName, AEmail: string): TCustomerRow;
var
  Input: TCustomerInput;
begin
  Input.Name := Trim(AName);
  Input.Email := Trim(AEmail);
  if IsNew then
    Result := FGateway.Insert(Input)
  else
    Result := FGateway.Update(FEditingId, Input, FEditingVersion);
end;

procedure TCustomersController.Remove(const ARow: TCustomerRow);
begin
  FGateway.Delete(ARow.Id, ARow.Version);
end;

end.
