unit Blueprint.Desktop.Frame.Base;

// Shared behavior for every desktop screen frame. A screen frame renders the
// state it receives and forwards user events to its dedicated controller; it
// never issues HTTP calls, reads JSON or applies business rules.

interface

uses
  System.Classes, System.SysUtils, Vcl.Forms,
  RhemaVCL.Dialog,
  Blueprint.Desktop.Api;

type
  TBlueprintFrame = class(TFrame)
  protected
    FSession: TSessionInfo;
    function HasPermission(const ACode: string): Boolean;
    procedure Failure(const ATitle, AError: string);
  public
    // Called once after the DFM controls exist and before the first load.
    procedure Bind(const AApi: TBlueprintApiClient;
      const ASession: TSessionInfo); virtual; abstract;
  end;

  TBlueprintFrameClass = class of TBlueprintFrame;

implementation

function TBlueprintFrame.HasPermission(const ACode: string): Boolean;
var
  Value: string;
begin
  if ACode = '' then Exit(True);
  for Value in FSession.Permissions do
    if SameText(Value, ACode) then Exit(True);
  Result := False;
end;

procedure TBlueprintFrame.Failure(const ATitle, AError: string);
begin
  TRhemDialog.Error(ATitle, AError);
end;

end.
