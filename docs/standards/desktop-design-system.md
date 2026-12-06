# Desktop design and Rhema VCL

Visual dependency: [rhema-vcl v0.1.0](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0). Its source remains external. Do not duplicate tokens, icons or controls.

- Every screen must be a separate Designer-compatible TFrame/TForm PAS/DFM pair with its own controller unit. All fixed controls and layout must be serialized in DFM. No Build/BuildEditor runtime construction of fixed screens. Dynamic data rows/cards are allowed.
- Theme through `TRhemTheme.Configure(tmLight/tmDark, palette)`. Palette choices and custom tokens come from Rhema VCL, not this app.
- Use [the Rhema VCL icon system](icon-system.md): `IconName` on buttons and grid columns, `TitleIcon` on cards, `TRhemIcons` for owner drawing. Design-time Object Inspector offers the upstream icon-name editor.
- Sidebar menus, page headers, CRUD actions, dashboard indicators and context menus use the same semantic icon language; verify icon names in `TRhemIcons.Names` before referring to them. Prefer native `TRhemButton` over custom icon controls.
- Grid maximized in browse mode; use `TRhemCard` for surfaces, consistent 8/12 px rounding and semantic colors.
- Button hierarchy: primary Save/New, secondary Cancel, danger Delete. Provide hover, focus and disabled feedback supported by library.
- Keep concise labels, tooltips, keyboard access, orderly tab sequence, high-DPI text visibility and readable contrast.
- Avoid raw `TPanel`/plain `TListView` for new main screens when Rhema substitutes exist.
- Do not hardcode accent colors in individual forms or DFM files.
- Tiny visual change: deterministic DFM lint and incremental desktop compile; no API/database rebuild. Full visual evidence only at a human-approved checkpoint.

See upstream [Rhema examples](https://github.com/wilsonsantaluz/rhema-vcl/blob/v0.1.0/docs/examples.md) and the [installed palette](https://github.com/wilsonsantaluz/rhema-vcl/blob/v0.1.0/docs/screenshots/designer-palette.png).
