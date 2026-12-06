unit Blueprint.Domain.Errors;

interface

uses System.SysUtils;

type
  EDomainValidation = class(Exception);
  ECustomerNotFound = class(Exception);
  ECustomerVersionConflict = class(Exception);
  EPermissionDenied = class(Exception);

implementation

end.
