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

The module generator creates a controller/view contract first. Actual DFM templates are reviewed and validated in Delphi before declared Designer-safe.
