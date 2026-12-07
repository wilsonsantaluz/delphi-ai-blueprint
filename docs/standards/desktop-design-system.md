# Desktop design and Rhema VCL

Visual dependency: [rhema-vcl v0.1.2](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.2). Its source remains external. Do not duplicate tokens, icons or controls.

- Every screen must be a separate Designer-compatible TFrame/TForm PAS/DFM pair with its own controller unit. All fixed controls and layout must be serialized in DFM. No Build/BuildEditor runtime construction of fixed screens. Dynamic data rows/cards are allowed.
- Theme through `TRhemTheme.Configure(tmLight/tmDark, palette)`. Palette choices and custom tokens come from Rhema VCL, not this app.
- Use [the Rhema VCL icon system](icon-system.md): `IconName` on buttons and grid columns, `TitleIcon` on cards, `TRhemIcons` for owner drawing. Design-time Object Inspector offers the upstream icon-name editor.
- Sidebar menus, page headers, CRUD actions, dashboard indicators and context menus use the same semantic icon language; verify icon names in `TRhemIcons.Names` before referring to them. Prefer native `TRhemButton` over custom icon controls.
- Grid maximized in browse mode; use `TRhemCard` for surfaces, consistent 8/12 px rounding and semantic colors.
- Button hierarchy: primary Save/New, secondary Cancel, danger Delete. Provide hover, focus and disabled feedback supported by library.
- Keep concise labels, tooltips, keyboard access, orderly tab sequence, high-DPI text visibility and readable contrast.
- Avoid raw `TPanel`/plain `TListView` for new main screens when Rhema substitutes exist.
## Spacing (mandatory)

- Surfaces never touch: cards that share a row or column are separated by 12 or 16 px (`AlignWithMargins`), and a window keeps 16 px around its cards.
- Card content has at least 16 px padding (32 px on dialogs such as sign-in).
- Cards in a row share the available width; the last one must not be clipped when the window shrinks.
- Layout containers are `TRhemCard` with `Variant = cvTransparent`. `TPanel` is forbidden (`scripts/check_dfm.py`): it ignores the theme and shows light strips in dark mode.
- Unthemed VCL surfaces (`TScrollBox`, `TCheckListBox`, `TLabel`) take their colors from `TRhemTheme.Tokens`.

- Do not hardcode accent colors in individual forms or DFM files.
- Tiny visual change: deterministic DFM lint and incremental desktop compile; no API/database rebuild. Full visual evidence only at a human-approved checkpoint.

See upstream [Rhema examples](https://github.com/wilsonsantaluz/rhema-vcl/blob/v0.1.2/docs/examples.md) and the [installed palette](https://github.com/wilsonsantaluz/rhema-vcl/blob/v0.1.2/docs/screenshots/designer-palette.png).
