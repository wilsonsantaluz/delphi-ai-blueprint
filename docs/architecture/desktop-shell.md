# Desktop shell (source preview)

`src/desktop/Blueprint.Desktop.Main.pas/.dfm` provides an initial **designer-authored** application shell using Rhema VCL v0.1.2. Seven sidebar navigation buttons use real upstream icons, and the Light/Dark buttons call `TRhemTheme.Configure`. `TBlueprintNavigationController` owns selection state and returns presentation metadata (page title and icon).

This is a **navigation/layout prototype**, not a functional CRUD or dashboard. Modules, HTTP client, loading/error states and actual grid editor views must still be connected. The shell has not been opened or compiled in Delphi 13; its DFM and package references must be verified by Codex on the Windows host.

Do not add data access or rules to the form. Connect module controllers and an API client after the API is implemented. Keep `RhemaVCL.*` units external; never vendor its 63 resource masks.
