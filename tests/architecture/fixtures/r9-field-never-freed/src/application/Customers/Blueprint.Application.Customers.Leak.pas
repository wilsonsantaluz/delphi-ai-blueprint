unit Blueprint.Application.Customers.Leak;

interface

type
  TLeak = class
  private
    FList: TObject;
  public
    constructor Create;
  end;

implementation

constructor TLeak.Create;
begin
  FList := TObject.Create;
end;

end.
