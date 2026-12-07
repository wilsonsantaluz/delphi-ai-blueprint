unit Blueprint.Api.Core.Errors;

// Maps application and domain exceptions to the stable REST error envelope
// { "error": { "code", "message" }, "request_id" }.

interface

uses
  System.SysUtils,
  System.Rtti,
  Dext.Web.Interfaces;

type
  ETooManyRequests = class(Exception);

  // Wire shape of every error. Lowercase field names are the JSON names.
  TErrorBody = record
    code: string;
    message: string;
  end;

  TErrorEnvelope = record
    error: TErrorBody;
    request_id: string;
  end;

procedure WriteApiError(AContext: IHttpContext; const E: Exception);

implementation

uses
  Blueprint.Domain.Core.Errors,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.RequestContext;

function LooksLikeIntegrityViolation(const AValue: string): Boolean;
var
  Text: string;
begin
  Text := LowerCase(AValue);
  Result := (Pos('violation of primary or unique', Text) > 0) or
    (Pos('sqlcode -803', Text) > 0) or (Pos('sqlcode -530', Text) > 0) or
    (Pos('violation of foreign key', Text) > 0) or
    // Firebird 5 words a duplicate key as a duplicate in a unique index.
    (Pos('duplicate value', Text) > 0) or (Pos('unique index', Text) > 0);
end;

procedure MapException(const E: Exception; out AStatus: Integer;
  out ACode: string);
begin
  ACode := 'internal_error';
  AStatus := 500;
  if E is EMalformedJson then
  begin
    AStatus := 400;
    ACode := 'malformed_json';
  end
  else if E is EPreconditionRequired then
  begin
    AStatus := 428;
    ACode := 'precondition_required';
  end
  else if E is ETooManyRequests then
  begin
    AStatus := 429;
    ACode := 'too_many_requests';
  end
  else if E is EAuthentication then
  begin
    AStatus := 401;
    ACode := 'unauthenticated';
  end
  else if E is EPermissionDenied then
  begin
    AStatus := 403;
    ACode := 'forbidden';
  end
  else if E is ENotFound then
  begin
    AStatus := 404;
    ACode := 'not_found';
  end
  else if E is EVersionConflict then
  begin
    AStatus := 412;
    ACode := 'stale_version';
  end
  else if E is EDomainValidation then
  begin
    AStatus := 422;
    ACode := 'validation_error';
  end
  else if LooksLikeIntegrityViolation(E.Message) then
  begin
    AStatus := 409;
    ACode := 'conflict';
  end;
end;

procedure WriteApiError(AContext: IHttpContext; const E: Exception);
var
  Status: Integer;
  Code, MessageText, RequestId: string;
  Body: TErrorEnvelope;
  Request: TApiRequestContext;
begin
  MapException(E, Status, Code);
  if Status = 500 then
    MessageText := 'Unexpected failure. Contact the administrator with the request id.'
  else if Status = 409 then
    MessageText := 'A record with the same unique value already exists.'
  else
    MessageText := E.Message;

  RequestId := RequestIdOf(AContext);
  if Status = 500 then
  begin
    // Keep the technical detail in the logs while the client gets a safe text.
    try
      Request := RequestOf(AContext);
      if Request <> nil then
        Request.LogError('api.unhandled', E.ClassName + ': ' + E.Message);
    except
      // Diagnostics must never mask the original error.
    end;
  end;

  Body.error.code := Code;
  Body.error.message := MessageText;
  Body.request_id := RequestId;

  if Status = 401 then
    AContext.Response.AddHeader('WWW-Authenticate', 'Bearer');
  AContext.Response.Status(Status);
  AContext.Response.Json(TValue.From<TErrorEnvelope>(Body));
end;

end.
