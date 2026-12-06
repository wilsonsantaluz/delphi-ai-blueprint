# Rhema VCL icon system — canonical

The blueprint **consumes** the existing [Rhema VCL v0.1.0](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0); the icon resources and their renderer live **only in Rhema VCL**, not duplicated here.

## Usage

- Prefer the component property `IconName` on `TRhemButton`, `TitleIcon` on `TRhemCard`, and `IconName` on `TRhemGridColumn` (verify actual column behavior).
- At design time the installed `TRhemIconNameProperty` presents available icon names in Object Inspector; use it rather than inventing ad hoc glyphs.
- At runtime use `TRhemIcons.Exists('save')` and `TRhemIcons.Names` to inspect available icons, or `TRhemIcons.Draw` in **owner-drawn** controls.
- Icons are white PNG masks embedded as RCDATA in the Rhema VCL runtime .res. They are tinted with `TRhemTheme.Tokens` semantic colors at paint time; light/dark/palette changes **do not require new icon assets**.
- For a screen menu, prefer existing `TRhemButton.IconName` over a new graphic/icon implementation. Favor consistent names/intent (users, customers, roles, audit, logs, settings, search, add, edit, delete, refresh, save, cancel), **but verify each name exists in `TRhemIcons.Names` before using it**.
- Icon text must remain meaningful: tooltip/accessibility caption alongside icon, keyboard focus and disabled states.
- Theme changes occur on the VCL main thread. Icons use semantic tokens (Text, Accent, Danger, TextMuted), not hardcoded BGR/RGB literals.
- Do **not** copy `source/RhemaVCL.Icons.res`, `scripts/icons.py`, vector sources, `RhemaVCL.Theme`, `resources/RhemaVCL.Palette.dcr` or any related assets into this repo.
- Do **not** run rasterization/Skia pipelines on every build or UI edit. Icon regeneration is owned by the rhema-vcl library project, only when the icon collection changes.

## Examples

```pascal
uses RhemaVCL.Controls, RhemaVCL.Theme;

SaveButton.IconName := 'save';
SaveButton.Kind := bkPrimary;
DeleteButton.IconName := 'trash';  // only after TRhemIcons.Exists('trash') passes

if TRhemIcons.Exists('save') then
  SaveButton.IconName := 'save';
```

The names are examples, not a commitment that every string is available. The upstream library's Object Inspector editor and [icons guide](https://github.com/wilsonsantaluz/rhema-vcl/blob/v0.1.0/docs/icons.md) are authoritative.
