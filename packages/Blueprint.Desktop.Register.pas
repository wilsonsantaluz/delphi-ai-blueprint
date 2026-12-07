unit Blueprint.Desktop.Register;

// Design-time registration of the blueprint's VCL components.

interface

procedure Register;

implementation

uses
  System.Classes,
  Blueprint.Desktop.Core.MetricCard,
  Blueprint.Desktop.Core.NavButton;

procedure Register;
begin
  RegisterComponents('Delphi AI Blueprint', [TBlueprintNavButton, TBlueprintMetricCard]);
end;

end.
