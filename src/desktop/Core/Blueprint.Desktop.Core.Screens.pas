unit Blueprint.Desktop.Core.Screens;

// Base class and context of every screen hosted by the shell. A screen is a
// passive TFrame with its own DFM and a dedicated controller; it renders the
// state it receives and forwards user events. It never issues HTTP calls,
// reads JSON or applies business rules.

interface

uses
  System.Classes, System.SysUtils, Vcl.Forms,
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Session;

type
  // What the shell hands to a screen. Everything is borrowed: the connection
  // is owned by the composition root and outlives every screen.
  TScreenContext = record
    Connection: TApiConnection;
    Session: TSessionInfo;
    // Raised by a screen that changed the persisted theme; the shell reapplies it.
    OnThemeChanged: TNotifyEvent;
  end;

  // Navigation metadata a screen declares about itself.
  TScreenDescriptor = record
    // Stable navigation key, matched by TBlueprintNavButton.Route.
    Route: string;
    Title: string;
    // Rhema icon name shown in the content card.
    Icon: string;
    // Permission code required to open the screen; empty for none.
    Permission: string;
  end;

  TBlueprintFrame = class(TFrame)
  private
    FContext: TScreenContext;
  protected
    // Called by Bind once the context is set: create the controller here
    // (freeing any previous one) and load the first data.
    procedure Start; virtual; abstract;
    function HasPermission(const ACode: string): Boolean;
    procedure Failure(const ATitle, AError: string);
    property Context: TScreenContext read FContext;
  public
    class function Descriptor: TScreenDescriptor; virtual; abstract;
    // Called by the shell after the DFM controls exist, before the first paint.
    procedure Bind(const AContext: TScreenContext);
  end;

  TBlueprintFrameClass = class of TBlueprintFrame;

function ScreenDescriptor(const ARoute, ATitle, AIcon,
  APermission: string): TScreenDescriptor;

implementation

uses
  RhemaVCL.Dialog;

function ScreenDescriptor(const ARoute, ATitle, AIcon,
  APermission: string): TScreenDescriptor;
begin
  Result.Route := ARoute;
  Result.Title := ATitle;
  Result.Icon := AIcon;
  Result.Permission := APermission;
end;

procedure TBlueprintFrame.Bind(const AContext: TScreenContext);
begin
  FContext := AContext;
  Start;
end;

function TBlueprintFrame.HasPermission(const ACode: string): Boolean;
begin
  Result := FContext.Session.HasPermission(ACode);
end;

procedure TBlueprintFrame.Failure(const ATitle, AError: string);
begin
  TRhemDialog.Error(ATitle, AError);
end;

end.
