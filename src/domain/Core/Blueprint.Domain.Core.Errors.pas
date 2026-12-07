unit Blueprint.Domain.Core.Errors;

// Closed hierarchy of business errors. Every feature raises one of these
// generic classes; the transport maps each class to exactly one status code,
// so adding a feature never touches the error mapping.

interface

uses
  System.SysUtils;

type
  EDomainError = class(Exception);

  // Input or state violates an invariant (HTTP 422).
  EDomainValidation = class(EDomainError);

  // The addressed resource does not exist (HTTP 404).
  ENotFound = class(EDomainError);

  // Optimistic concurrency: the expected version is stale (HTTP 412).
  EVersionConflict = class(EDomainError);

  // No valid credentials or session (HTTP 401).
  EAuthentication = class(EDomainError);

  // Authenticated, but the permission is missing (HTTP 403).
  EPermissionDenied = class(EDomainError);

implementation

end.
