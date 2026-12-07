unit Blueprint.Application.Customers.CreateCustomer;

interface

uses
  Blueprint.Domain.Core.Errors, Blueprint.Domain.Customers.Customer;
type
  TCreateCustomer = class
  private
    FOwned: TObject;
  public
    constructor Create;
    destructor Destroy; override;
  end;

implementation

constructor TCreateCustomer.Create;
begin
  FOwned := TObject.Create;
end;

destructor TCreateCustomer.Destroy;
begin
  FreeAndNil(FOwned);
  inherited;
end;

end.
