unit Blueprint.Api.Lifecycle.Tests;

// Experimental verification of the Dext v1.0.1 object lifecycles the API
// depends on (audit defect O7). The assertions record what the pinned version
// actually does, measured with constructor/destructor counters, instead of
// assuming that interfaces or the DI container manage memory:
//   - Scoped class and interface services are released with their scope.
//   - Transient *class* services are never freed by the container.
//   - Constructor injection fills parameters from the scope, but a missing
//     dependency is NOT reported: the object is built with a nil field.
//   - Attribute controllers are created and freed once per HTTP request, and
//     their scoped dependencies die with the request (loopback HTTP, no DB).
//
// Every provider/scope is held in an explicit local and released explicitly:
// an interface returned by a function call (Scope.ServiceProvider) otherwise
// lives in a hidden temporary until the routine ends and keeps the scope alive.

interface

uses
  DUnitX.TestFramework,
  Dext.Web.Interfaces, Dext.Web.Routing.Attributes;

type
  // Declared in the interface section: Dext's controller scanner enumerates
  // TRttiContext.GetTypes, which only lists public (interface-section) types.
  IProbe = interface
    ['{6F1C2E0B-8F43-4C35-9B1C-3C7B8C6E2A10}']
    function Marker: Integer;
  end;

  [ApiController('')]
  TProbeController = class
  private
    FProbe: IProbe;
  public
    constructor Create(const AProbe: IProbe);
    destructor Destroy; override;
    [HttpGet('/probe')]
    function Get(AContext: IHttpContext): IResult;
  end;

  [TestFixture]
  TDextContainerLifecycleTests = class
  public
    // Dext caches one activator plan per class on first resolution, and the
    // first BuildServiceProvider stores itself in TDextServices.DefaultProvider
    // until finalization. Both are process-wide caches, not per-scope leaks;
    // resolve every probe class once so the measured tests start warm.
    [SetupFixture] procedure WarmUpActivatorCaches;
    [Setup] procedure ResetCounters;
    [Test] procedure ScopedClassIsFreedWhenScopeIsReleased;
    [Test] procedure ScopedInterfaceIsReleasedWithScope;
    [Test] procedure ScopedResolvesOneInstancePerScope;
    [Test] procedure TransientClassIsNotFreedByContainer;
    [Test] procedure ConstructorInjectionReceivesScopedDependency;
    [Test] procedure MissingConstructorDependencyIsNotDetected;
  end;

  [TestFixture]
  TDextControllerLifecycleTests = class
  public
    [Setup] procedure ResetCounters;
    // Indy worker threads and Dext's route/RTTI caches are created on the
    // first request and live until shutdown, so per-test byte deltas are not
    // meaningful here; the counters below are the lifecycle evidence and the
    // runner's ReportMemoryLeaksOnShutdown catches genuine leaks.
    [Test] [IgnoreMemoryLeaks]
    procedure ControllerAndScopedDependencyLiveForOneRequest;
  end;

implementation

uses
  System.SysUtils, System.SyncObjs, System.Net.HttpClient,
  Dext.DI.Interfaces, Dext.DI.Core,
  Dext.Web, Dext.Web.Results,
  Blueprint.Api.Server.Host;

var
  Created, Destroyed: Integer;           // probe services
  ControllersCreated, ControllersDestroyed: Integer;

type
  IUnregistered = interface
    ['{0B7E5A51-2D2C-4F6E-A0E7-4E0C2F6A9D11}']
  end;

  TProbeObject = class
  public
    constructor Create;
    destructor Destroy; override;
  end;

  TProbeService = class(TInterfacedObject, IProbe)
  public
    constructor Create;
    destructor Destroy; override;
    function Marker: Integer;
  end;

  TProbeConsumer = class
  private
    FProbe: IProbe;
  public
    constructor Create(const AProbe: IProbe);
    property Probe: IProbe read FProbe;
  end;

  TNeedsUnregistered = class
  private
    FDependency: IUnregistered;
  public
    constructor Create(const ADependency: IUnregistered);
    property Dependency: IUnregistered read FDependency;
  end;

constructor TProbeObject.Create;
begin
  inherited Create;
  TInterlocked.Increment(Created);
end;

destructor TProbeObject.Destroy;
begin
  TInterlocked.Increment(Destroyed);
  inherited;
end;

constructor TProbeService.Create;
begin
  inherited Create;
  TInterlocked.Increment(Created);
end;

destructor TProbeService.Destroy;
begin
  TInterlocked.Increment(Destroyed);
  inherited;
end;

function TProbeService.Marker: Integer;
begin
  Result := 42;
end;

constructor TProbeConsumer.Create(const AProbe: IProbe);
begin
  inherited Create;
  FProbe := AProbe;
end;

constructor TNeedsUnregistered.Create(const ADependency: IUnregistered);
begin
  inherited Create;
  FDependency := ADependency;
end;

constructor TProbeController.Create(const AProbe: IProbe);
begin
  inherited Create;
  FProbe := AProbe;
  TInterlocked.Increment(ControllersCreated);
end;

destructor TProbeController.Destroy;
begin
  TInterlocked.Increment(ControllersDestroyed);
  inherited;
end;

function TProbeController.Get(AContext: IHttpContext): IResult;
begin
  if (FProbe = nil) or (FProbe.Marker <> 42) then
    Result := Results.StatusCode(500)
  else
    Result := Results.Ok;
end;

procedure ResetAll;
begin
  Created := 0;
  Destroyed := 0;
  ControllersCreated := 0;
  ControllersDestroyed := 0;
end;

{ TDextContainerLifecycleTests }

procedure TDextContainerLifecycleTests.WarmUpActivatorCaches;
var
  Services: TDextServices;
  Root, Scoped: IServiceProvider;
  Scope: IServiceScope;
begin
  Services := TDextServices.New;
  Services.AddScoped<IProbe, TProbeService>;
  Services.AddScoped<TProbeObject>;
  Services.AddScoped<TProbeConsumer>;
  Services.AddScoped<TNeedsUnregistered>;
  Root := Services.BuildServiceProvider;
  Scope := Root.CreateScope;
  Scoped := Scope.ServiceProvider;
  TDextServices.GetRequiredServiceObject<TProbeObject>(Scoped);
  TDextServices.GetRequiredServiceObject<TProbeConsumer>(Scoped);
  TDextServices.GetRequiredServiceObject<TNeedsUnregistered>(Scoped);
  Scoped := nil;
  Scope := nil;
  Root := nil;
end;

procedure TDextContainerLifecycleTests.ResetCounters;
begin
  ResetAll;
end;

procedure TDextContainerLifecycleTests.ScopedClassIsFreedWhenScopeIsReleased;
var
  Services: TDextServices;
  Root, Scoped: IServiceProvider;
  Scope: IServiceScope;
begin
  Services := TDextServices.New;
  Services.AddScoped<TProbeObject>;
  Root := Services.BuildServiceProvider;
  Scope := Root.CreateScope;
  Scoped := Scope.ServiceProvider;
  Assert.IsNotNull(TDextServices.GetRequiredServiceObject<TProbeObject>(Scoped));
  Assert.AreEqual(1, Created);
  Assert.AreEqual(0, Destroyed);
  Scoped := nil;
  Scope := nil;
  Assert.AreEqual(1, Destroyed, 'scoped class instance must be freed with its scope');
  Root := nil;
end;

procedure TDextContainerLifecycleTests.ScopedInterfaceIsReleasedWithScope;
var
  Services: TDextServices;
  Root, Scoped: IServiceProvider;
  Scope: IServiceScope;
  Probe: IProbe;
begin
  Services := TDextServices.New;
  Services.AddScoped<IProbe, TProbeService>;
  Root := Services.BuildServiceProvider;
  Scope := Root.CreateScope;
  Scoped := Scope.ServiceProvider;
  Probe := TDextServices.GetRequiredService<IProbe>(Scoped);
  Assert.AreEqual(42, Probe.Marker);
  Probe := nil;
  Assert.AreEqual(0, Destroyed, 'the scope keeps its instance while alive');
  Scoped := nil;
  Scope := nil;
  Assert.AreEqual(1, Destroyed, 'scoped interface must be released with its scope');
  Root := nil;
end;

procedure TDextContainerLifecycleTests.ScopedResolvesOneInstancePerScope;
var
  Services: TDextServices;
  Root, FirstProvider, SecondProvider: IServiceProvider;
  First, Second: IServiceScope;
  A, B, C: IProbe;
begin
  Services := TDextServices.New;
  Services.AddScoped<IProbe, TProbeService>;
  Root := Services.BuildServiceProvider;
  First := Root.CreateScope;
  Second := Root.CreateScope;
  FirstProvider := First.ServiceProvider;
  SecondProvider := Second.ServiceProvider;
  A := TDextServices.GetRequiredService<IProbe>(FirstProvider);
  B := TDextServices.GetRequiredService<IProbe>(FirstProvider);
  C := TDextServices.GetRequiredService<IProbe>(SecondProvider);
  Assert.IsTrue(A = B, 'same scope must return the same instance');
  Assert.IsFalse(A = C, 'different scopes must not share an instance');
  A := nil; B := nil; C := nil;
  FirstProvider := nil; SecondProvider := nil;
  First := nil; Second := nil;
  Assert.AreEqual(2, Destroyed);
  Root := nil;
end;

procedure TDextContainerLifecycleTests.TransientClassIsNotFreedByContainer;
var
  Services: TDextServices;
  Root, Scoped: IServiceProvider;
  Scope: IServiceScope;
  Instance: TProbeObject;
begin
  Services := TDextServices.New;
  Services.AddTransient<TProbeObject>;
  Root := Services.BuildServiceProvider;
  Scope := Root.CreateScope;
  Scoped := Scope.ServiceProvider;
  Instance := TDextServices.GetRequiredServiceObject<TProbeObject>(Scoped);
  Scoped := nil;
  Scope := nil;
  Root := nil;
  // Documented Dext behaviour: whoever resolves a transient class owns it.
  Assert.AreEqual(0, Destroyed, 'container must not free a transient class instance');
  Instance.Free;
  Assert.AreEqual(1, Destroyed);
end;

procedure TDextContainerLifecycleTests.ConstructorInjectionReceivesScopedDependency;
var
  Services: TDextServices;
  Root, Scoped: IServiceProvider;
  Scope: IServiceScope;
  Consumer: TProbeConsumer;
  Probe: IProbe;
begin
  Services := TDextServices.New;
  Services.AddScoped<IProbe, TProbeService>;
  Services.AddScoped<TProbeConsumer>;
  Root := Services.BuildServiceProvider;
  Scope := Root.CreateScope;
  Scoped := Scope.ServiceProvider;
  Consumer := TDextServices.GetRequiredServiceObject<TProbeConsumer>(Scoped);
  Probe := TDextServices.GetRequiredService<IProbe>(Scoped);
  Assert.IsNotNull(Consumer.Probe, 'constructor parameter must be injected');
  Assert.IsTrue(Consumer.Probe = Probe, 'injected dependency must be the scope instance');
  Probe := nil;
  Scoped := nil;
  Scope := nil;
  Assert.AreEqual(1, Destroyed, 'consumer and its dependency are released with the scope');
  Root := nil;
end;

procedure TDextContainerLifecycleTests.MissingConstructorDependencyIsNotDetected;
var
  Services: TDextServices;
  Root, Scoped: IServiceProvider;
  Scope: IServiceScope;
  Instance: TNeedsUnregistered;
begin
  // Characterisation of a hazard in the pinned version: when no constructor
  // is satisfiable, the activator falls back to the inherited parameterless
  // TObject.Create and returns an object whose dependency is nil. The
  // blueprint therefore registers use cases and controllers through explicit
  // factories (compile-checked) instead of relying on reflective activation.
  // If Dext starts rejecting this, the test fails and the rule can be relaxed.
  Services := TDextServices.New;
  Services.AddScoped<TNeedsUnregistered>;
  Root := Services.BuildServiceProvider;
  Scope := Root.CreateScope;
  Scoped := Scope.ServiceProvider;
  Instance := TDextServices.GetRequiredServiceObject<TNeedsUnregistered>(Scoped);
  Assert.IsNotNull(Instance);
  Assert.IsNull(Instance.Dependency, 'Dext now detects missing dependencies; revisit the factory rule');
  Scoped := nil;
  Scope := nil;
  Root := nil;
end;

{ TDextControllerLifecycleTests }

procedure TDextControllerLifecycleTests.ResetCounters;
begin
  ResetAll;
end;

procedure TDextControllerLifecycleTests.ControllerAndScopedDependencyLiveForOneRequest;
const
  Requests = 3;
  Port = 18731;
var
  App: IWebApplication;
  Client: THTTPClient;
  I, Status: Integer;
begin
  App := WebApplication;
  App.Services.AddControllers;
  App.Services.AddScoped<IProbe, TProbeService>;
  App.MapControllers;
  App.UseServerFactory(LoopbackServerFactory());
  App.Start(Port);
  try
    Client := THTTPClient.Create;
    try
      for I := 1 to Requests do
      begin
        Status := Client.Get(Format('http://127.0.0.1:%d/probe', [Port])).StatusCode;
        Assert.AreEqual(200, Status, 'probe request failed');
      end;
    finally
      Client.Free;
    end;
  finally
    App.Stop;
    App := nil;
  end;
  Assert.AreEqual(Requests, ControllersCreated, 'one controller per request');
  Assert.AreEqual(Requests, ControllersDestroyed, 'every controller freed by Dext');
  Assert.AreEqual(Requests, Created, 'one scoped dependency per request');
  Assert.AreEqual(Requests, Destroyed, 'scoped dependency released with the request');
end;

initialization
  TProbeController.ClassName; // keep the probe controller linked for the RTTI scan
  TDUnitX.RegisterTestFixture(TDextContainerLifecycleTests);
  TDUnitX.RegisterTestFixture(TDextControllerLifecycleTests);

end.
