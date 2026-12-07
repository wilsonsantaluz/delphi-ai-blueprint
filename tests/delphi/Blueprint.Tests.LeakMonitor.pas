unit Blueprint.Tests.LeakMonitor;

// Per-test leak detection for the DUnitX runners. DUnitX ships a no-op monitor
// by default, so "Tests Leaked: 0" meant nothing until this monitor was
// registered. It compares the bytes held by the built-in memory manager before
// and after setup, test and teardown, exactly like DUnitX's FastMM4 monitor,
// without requiring FastMM4. Registration is explicit (called from the .dpr);
// there is no initialization-section side effect.
//
// Process-wide RTL singletons that are created lazily on first use (for
// example TTimeZone.Local, the EConvertError path of StringToGUID) are not
// leaks: they are freed at finalization, which ReportMemoryLeaksOnShutdown
// verifies. WarmUpRuntime touches them once before the first test so that the
// per-test deltas only show allocations the test itself failed to release.

{$WARN SYMBOL_PLATFORM OFF} // GetMemoryManagerState is Windows/RTL-specific

interface

procedure UseAllocationLeakMonitor;

implementation

uses
  System.SysUtils,
  System.DateUtils,
  DUnitX.TestFramework,
  DUnitX.ServiceLocator;

type
  TAllocationLeakMonitor = class(TInterfacedObject, IMemoryLeakMonitor)
  private
    FPreSetup, FPostSetup: Int64;
    FPreTest, FPostTest: Int64;
    FPreTearDown, FPostTearDown: Int64;
    class function Allocated: Int64; static;
  public
    procedure PreSetup;
    procedure PostSetUp;
    procedure PreTest;
    procedure PostTest;
    procedure PreTearDown;
    procedure PostTearDown;
    function SetUpMemoryAllocated: Int64;
    function TearDownMemoryAllocated: Int64;
    function TestMemoryAllocated: Int64;
  end;

class function TAllocationLeakMonitor.Allocated: Int64;
var
  State: TMemoryManagerState;
  Small: TSmallBlockTypeState;
begin
  GetMemoryManagerState(State);
  Result := State.TotalAllocatedMediumBlockSize + State.TotalAllocatedLargeBlockSize;
  for Small in State.SmallBlockTypeStates do
    Inc(Result, Int64(Small.UseableBlockSize) * Small.AllocatedBlockCount);
end;

procedure TAllocationLeakMonitor.PreSetup;
begin
  FPreSetup := Allocated;
end;

procedure TAllocationLeakMonitor.PostSetUp;
begin
  FPostSetup := Allocated;
end;

procedure TAllocationLeakMonitor.PreTest;
begin
  FPreTest := Allocated;
end;

procedure TAllocationLeakMonitor.PostTest;
begin
  FPostTest := Allocated;
end;

procedure TAllocationLeakMonitor.PreTearDown;
begin
  FPreTearDown := Allocated;
end;

procedure TAllocationLeakMonitor.PostTearDown;
begin
  FPostTearDown := Allocated;
end;

function TAllocationLeakMonitor.SetUpMemoryAllocated: Int64;
begin
  Result := FPostSetup - FPreSetup;
end;

function TAllocationLeakMonitor.TestMemoryAllocated: Int64;
begin
  Result := FPostTest - FPreTest;
end;

function TAllocationLeakMonitor.TearDownMemoryAllocated: Int64;
begin
  Result := FPostTearDown - FPreTearDown;
end;

procedure WarmUpRuntime;
begin
  TTimeZone.Local.ToUniversalTime(Now);
  try
    StringToGUID('{not-a-guid-00000000000000000000000}');
  except
    on EConvertError do ;
  end;
end;

procedure UseAllocationLeakMonitor;
begin
  WarmUpRuntime;
  TDUnitXServiceLocator.DefaultContainer.RegisterType<IMemoryLeakMonitor>(
    function: IMemoryLeakMonitor
    begin
      Result := TAllocationLeakMonitor.Create;
    end);
end;

end.
