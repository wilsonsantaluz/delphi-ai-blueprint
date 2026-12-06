# CRUD screen archetype — unverified DFM example

`python scripts/new_screen.py --name Suppliers` creates an embedded-editor PAS/DFM frame under `src/generated/Suppliers/Desktop`.

The template captures structural intent only: `PageBody`, `ToolbarCard`, `ListGrid`, `EditorCard`, `ButtonSave`, `ButtonCancel`. It **must be opened, saved and built** with Delphi 13 and Rhema VCL before being declared Designer-compatible.

IconName values are illustrative. Check names against `TRhemIcons.Names` or Object Inspector. Never regenerate or copy Rhema icon resources from this repository.

Controller events, DTO binding and editor form fields are intentionally not created by static copy.
