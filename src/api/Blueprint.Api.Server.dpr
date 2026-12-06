program Blueprint.Api.Server;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Horse,
  Blueprint.Api.Health in 'Blueprint.Api.Health.pas';

var
  Port: Integer;
begin
  // Deliberately loopback-only until session/auth/TLS policies are implemented.
  Port := 8080;
  RegisterHealthRoute;
  Writeln('Blueprint health-only API at http://127.0.0.1:', Port);
  THorse.Listen(Port, '127.0.0.1');
end.
