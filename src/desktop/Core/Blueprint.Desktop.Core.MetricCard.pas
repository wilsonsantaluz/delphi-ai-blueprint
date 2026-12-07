unit Blueprint.Desktop.Core.MetricCard;

// Dashboard indicator: a Rhema metric card tinted by a semantic tone, with a
// hover highlight. Colors come from the theme tokens only.
//
// Runtime package: packages\BlueprintDesktopR. Design-time registration:
// packages\BlueprintDesktopD. The application links this unit statically.

interface

uses
  System.Classes, Winapi.Messages, Vcl.Controls,
  RhemaVCL.Controls, RhemaVCL.Theme;

type
  TBlueprintMetricCard = class(TRhemCard)
  private
    FTone: TRhemTone;
    FHover: Boolean;
    procedure SetTone(const AValue: TRhemTone);
    procedure CMMouseEnter(var AMessage: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var AMessage: TMessage); message CM_MOUSELEAVE;
  protected
    procedure Paint; override;
  published
    // Title is the value, Description the legend, TitleIcon the badge.
    property Tone: TRhemTone read FTone write SetTone default rtNeutral;
  end;

implementation

uses
  System.Types, Vcl.Graphics;

procedure TBlueprintMetricCard.SetTone(const AValue: TRhemTone);
begin
  if FTone = AValue then Exit;
  FTone := AValue;
  Invalidate;
end;

procedure TBlueprintMetricCard.CMMouseEnter(var AMessage: TMessage);
begin
  inherited;
  FHover := True;
  Invalidate;
end;

procedure TBlueprintMetricCard.CMMouseLeave(var AMessage: TMessage);
begin
  inherited;
  FHover := False;
  Invalidate;
end;

procedure TBlueprintMetricCard.Paint;
var
  T: TRhemTokens;
  Color, Fill, Border, Badge: TColor;
  Stroke: Single;
  X, Y: Integer;
begin
  T := Tokens;
  Color := T.ToneColor(FTone);
  Fill := T.ToneSoft(FTone);
  Border := RhemBlend(Fill, Color, 0.25);
  Badge := RhemBlend(Fill, Color, 0.18);
  Stroke := CurrentPPI / 96;
  if FHover then
  begin
    Fill := RhemBlend(Fill, Color, 0.12);
    Border := Color;
    Badge := RhemBlend(Fill, Color, 0.25);
    Stroke := 2 * CurrentPPI / 96;
  end;
  Canvas.Brush.Color := RhemParentSurface(Self);
  Canvas.FillRect(ClientRect);
  RhemFillRoundRect(Canvas, ClientRect, S(TRhemMetrics.RadiusLarge), Fill,
    Border, Stroke);

  X := Padding.Left;
  Y := Height div 2;
  if TitleIcon <> '' then
  begin
    RhemFillRoundRect(Canvas, Rect(X, Y - S(20), X + S(40), Y + S(20)), S(10),
      Badge, clNone);
    TRhemIcons.Draw(Canvas, TitleIcon, Rect(X, Y - S(20), X + S(40), Y + S(20)),
      S(20), Color);
    Inc(X, S(54));
  end;
  SetFont(17, T.Text, [fsBold]);
  RhemDrawText(Canvas, Title, Rect(X, Y - S(27), Width - Padding.Right, Y + S(3)));
  SetFont(TRhemMetrics.FontSize, T.TextMuted);
  RhemDrawText(Canvas, Description,
    Rect(X, Y + S(1), Width - Padding.Right, Y + S(23)));
end;

end.
