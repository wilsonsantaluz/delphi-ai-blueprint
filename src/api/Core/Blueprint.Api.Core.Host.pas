unit Blueprint.Api.Core.Host;

// Loopback-only HTTP host. Dext's bundled Indy host binds every interface;
// the API must stay reachable only from 127.0.0.1, so this host reuses the
// public Dext Indy adapters and binds the socket explicitly.

interface

uses
  System.SysUtils,
  IdHTTPServer, IdContext, IdCustomHTTPServer, IdSocketHandle,
  Dext.Web.Interfaces, Dext.DI.Interfaces;

type
  TLoopbackWebServer = class(TInterfacedObject, IWebHost)
  private
    FPort: Integer;
    FPipeline: TRequestDelegate;
    FServices: IServiceProvider;
    FServer: TIdHTTPServer;
    procedure HandleCommand(AContext: TIdContext;
      ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
    procedure HandleParseAuthentication(AContext: TIdContext;
      const AAuthType, AAuthData: string; var VUsername, VPassword: string;
      var Handled: Boolean);
  public
    constructor Create(const APort: Integer; const APipeline: TRequestDelegate;
      const AServices: IServiceProvider);
    destructor Destroy; override;
    function GetPort: Integer;
    procedure Run;
    procedure Start;
    procedure Stop;
  end;

function LoopbackServerFactory: TServerFactory;

implementation

uses
  Dext.Web.Indy;

function LoopbackServerFactory: TServerFactory;
begin
  Result := function(APort: Integer; APipeline: TRequestDelegate;
    AServices: IServiceProvider): IWebHost
    begin
      Result := TLoopbackWebServer.Create(APort, APipeline, AServices);
    end;
end;

constructor TLoopbackWebServer.Create(const APort: Integer;
  const APipeline: TRequestDelegate; const AServices: IServiceProvider);
var
  Binding: TIdSocketHandle;
begin
  inherited Create;
  FPort := APort;
  FPipeline := APipeline;
  FServices := AServices;

  FServer := TIdHTTPServer.Create(nil);
  FServer.DefaultPort := FPort;
  FServer.OnCommandGet := HandleCommand;
  FServer.OnCommandOther := HandleCommand;
  // Indy rejects unknown schemes (Bearer) while parsing the Authorization
  // header and answers 401 before the pipeline runs. Mark the header as
  // handled so the API middleware authenticates the token instead.
  FServer.OnParseAuthentication := HandleParseAuthentication;
  FServer.ParseParams := True;
  FServer.KeepAlive := True;
  FServer.ServerSoftware := 'Blueprint API';

  // The public surface is loopback-only by design.
  FServer.Bindings.Clear;
  Binding := FServer.Bindings.Add;
  Binding.IP := '127.0.0.1';
  Binding.Port := FPort;
end;

destructor TLoopbackWebServer.Destroy;
begin
  Stop;
  FServer.Free;
  FPipeline := nil;
  FServices := nil;
  inherited Destroy;
end;

function TLoopbackWebServer.GetPort: Integer;
begin
  Result := FPort;
end;

procedure TLoopbackWebServer.HandleCommand(AContext: TIdContext;
  ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
var
  DextContext: IHttpContext;
begin
  try
    DextContext := TDextIndyHttpContext.Create(AContext, ARequestInfo,
      AResponseInfo, FServices);
    FPipeline(DextContext);
  except
    on E: Exception do
    begin
      // The API middleware answers application errors; this is a last resort
      // for failures raised by the transport itself.
      AResponseInfo.ResponseNo := 500;
      AResponseInfo.ContentText := 'Internal Server Error';
      AResponseInfo.ContentType := 'text/plain; charset=utf-8';
    end;
  end;
end;

procedure TLoopbackWebServer.HandleParseAuthentication(AContext: TIdContext;
  const AAuthType, AAuthData: string; var VUsername, VPassword: string;
  var Handled: Boolean);
begin
  // Bearer tokens are validated by Blueprint.Api.Core.Middleware, not by Indy.
  Handled := True;
end;

procedure TLoopbackWebServer.Start;
begin
  if not FServer.Active then
    FServer.Active := True;
end;

procedure TLoopbackWebServer.Run;
begin
  Start;
  while FServer.Active do
    Sleep(100);
end;

procedure TLoopbackWebServer.Stop;
begin
  if FServer.Active then
    FServer.Active := False;
end;

end.
