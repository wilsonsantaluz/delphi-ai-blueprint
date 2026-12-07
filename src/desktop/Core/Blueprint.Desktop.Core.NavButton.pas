unit Blueprint.Desktop.Core.NavButton;

// A Rhema button that names the screen it opens. The menu stays in the shell's
// DFM and each button carries its route as a published, designer-editable
// property, so navigation never depends on Tag or HelpKeyword values.
//
// Runtime package: packages\BlueprintDesktopR (requires RhemaVCLR).
// Design-time registration: packages\BlueprintDesktopD (palette page
// "Delphi AI Blueprint"). The application links this unit statically.

interface

uses
  System.Classes,
  RhemaVCL.Controls;

type
  TBlueprintNavButton = class(TRhemButton)
  private
    FRoute: string;
  published
    // Route of a screen registered in TModuleRegistry, e.g. 'customers'.
    property Route: string read FRoute write FRoute;
  end;

implementation

end.
