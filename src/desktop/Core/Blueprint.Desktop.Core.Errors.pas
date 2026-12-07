unit Blueprint.Desktop.Core.Errors;

// The error a gateway raises when the API refuses a request. It belongs to the
// gateway contract, not to the transport, so controllers can catch it without
// depending on Blueprint.Desktop.Core.Http.

interface

uses
  System.SysUtils;

type
  EBlueprintApi = class(Exception)
  private
    FStatus: Integer;
    FCode: string;
    FRequestId: string;
  public
    constructor Create(const AStatus: Integer; const ACode, AMessage,
      ARequestId: string);
    property Status: Integer read FStatus;
    property Code: string read FCode;
    property RequestId: string read FRequestId;
  end;

implementation

constructor EBlueprintApi.Create(const AStatus: Integer; const ACode, AMessage,
  ARequestId: string);
begin
  inherited Create(AMessage);
  FStatus := AStatus;
  FCode := ACode;
  FRequestId := ARequestId;
end;

end.
