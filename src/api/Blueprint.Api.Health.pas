unit Blueprint.Api.Health;

interface

procedure RegisterHealthRoute;

implementation

uses Horse;

// Minimal standalone Horse API; see docs/validation.md for host evidence.
// Source signature based on the pinned Horse 3.3.16 integration used in RhemAlice Food.
procedure RegisterHealthRoute;
begin
  THorse.Get('/health',
    procedure(Req: THorseRequest; Res: THorseResponse)
    begin
      Res.ContentType('application/json; charset=utf-8').Status(200).
        Send('{"status":"ok"}');
    end);
end;

end.
