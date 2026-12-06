# Desktop CRUD lifecycle (canonical)

**Based on the current RhemAlice Food working convention**: list-first, embedded editor (not an always-visible side panel), controllers own screen state.

- Main page: one maximized grid in a `TRhemCard` with title/toolbar; search, filters, pagination and action buttons.
- At rest: editor `Visible=False`, grid fills available space.
- **New** or **Edit**: controller enters edit state, hides grid/list, displays the embedded editor; fields are filled with DTOs from API.
- **Save**: use case via HTTP client; success returns to grid, refreshes selection; failure preserves editor and displays validation; do not silently close.
- **Cancel**: discard unsaved editor state; return to grid. The button must truly close the editor.
- **Delete**: confirmation + authorized API operation; do not replace deletion with automatic inactivation.
- Modals are for punctual operations (confirm, PIN, pairing, short option dialog), not permanent CRUD editor.
- Components: `TRhemCard`, `TRhemButton`, `TRhemDataGrid`, `TRhemSearchBox`, `TRhemTabBar`, `TRhemPagination`, `TRhemDialog`.
- No `TActionList`-driven business logic on forms. Forms forward events to a screen controller.
- Use one base screen shell for common layout when genuinely reusable; avoid premature deep inheritance.

## Grid toolbar: filter, columns, export

Every CRUD list screen carries the same four icon-only toolbar actions, wired in the frame and implemented by `TRhemDataGrid` — never reimplemented by the screen:

- **Filter** (`IconName = 'filter'`) → `ListGrid.ShowFilterPanel(ButtonFilter)`. Opens the per-column filter popup. Rhema VCL offers it **only in `dmClient`**; in `dmServer` the component displays an explanatory dialog and the API-side search is the supported path.
- **Columns** (`IconName = 'columns'`) → `ListGrid.ShowColumnChooser(ButtonColumns)`. Toggles column visibility at runtime.
- **Export** (`IconName = 'download'`) → `ListGrid.ExportWithDialog`. Writes the visible columns/loaded rows to CSV through a save dialog.
- **Refresh** (`IconName = 'refresh'`) → the frame's `Reload`, as before.

### Client-first loading

To keep the filter panel and local sorting available while the list is small, load a bounded client page first (`page_size` up to the API maximum, 100 in this blueprint). If the API reports more rows than were loaded, switch `ListGrid.DataMode := dmServer` and reload, delegating search, sort and paging to the API. The Customers frame is the reference implementation; `templates/screens/crud-list` carries the same structure.

## DFM serialization rules (Delphi 13)

- **Never write `TabOrder` on the root object of a frame or form.** In Delphi 13 the frame root is not a tab-stop child control, so the IDE raises *"Property TabOrder does not exist"* when reading the DFM. Child controls that are real windowed controls (for example `TEdit`) still serialize `TabOrder`.
- Do not emit properties the target Delphi version does not publish. Every control/property pair in a DFM must come from the pinned Rhema VCL release or the VCL itself; if unsure, verify in the IDE before adding it to a template.
- Edit the templates under `templates/screens/` first, then regenerate/replace screen DFMs; hand-fixing only the generated DFM leaves the generator producing the same defect.
- `python scripts/check_dfm.py` fails a root object that declares `TabOrder`; run it with `python scripts/validate.py fast` after any DFM change.

The module generator creates a controller/view contract first. Actual DFM templates are reviewed and validated in Delphi before declared Designer-safe.
