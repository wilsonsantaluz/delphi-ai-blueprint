unit Blueprint.Desktop.Core.NativeTheme;

// Makes the few native VCL controls look like their Rhema neighbours.

interface

uses
  Vcl.Controls, Vcl.StdCtrls;

// Rhema body font; muted by default.
procedure ThemeLabel(const ALabel: TLabel; const AMuted: Boolean = True);
// Rhema font and, in dark mode, the dark Windows theme for the native parts
// (scroll bars, combo box).
procedure ThemeNative(const AControl: TWinControl; const ADarkClass: string = 'DarkMode_Explorer');

implementation

uses
  Winapi.UxTheme, RhemaVCL.Theme;

type
  TControlAccess = class(TControl);

procedure ApplyBodyFont(const AControl: TControl; const AMuted: Boolean);
var
  Tokens: TRhemTokens;
begin
  Tokens := TRhemTheme.Tokens;
  if AMuted then
    TRhemTheme.ApplyFont(TControlAccess(AControl).Font, AControl,
      TRhemMetrics.FontSize, Tokens.TextMuted)
  else
    TRhemTheme.ApplyFont(TControlAccess(AControl).Font, AControl,
      TRhemMetrics.FontSize, Tokens.Text);
end;

procedure ThemeLabel(const ALabel: TLabel; const AMuted: Boolean);
begin
  ApplyBodyFont(ALabel, AMuted);
end;

procedure ThemeNative(const AControl: TWinControl; const ADarkClass: string);
begin
  ApplyBodyFont(AControl, False);
  AControl.HandleNeeded;
  if TRhemTheme.Tokens.Dark then
    SetWindowTheme(AControl.Handle, PChar(ADarkClass), nil)
  else
    SetWindowTheme(AControl.Handle, nil, nil);
end;

end.
