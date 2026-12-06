# Available upstream Rhema icons (v0.1.0)

The **63 icon names** below were read from the upstream `SHAPES` dictionary, not invented. The blueprint consumes the upstream library's runtime `TRhemIcons` and installed design-time property editor.

| Module or action | Recommended icon |
|---|---|
| Dashboard | `dashboard` |
| Customers | `users` or `user` |
| Users | `users` |
| Roles / permissions | `shield` or `key` |
| Audit | `list`, `check` |
| Technical logs | `bolt`, `alert` |
| Settings | `settings` |
| Add | `plus` |
| Edit | `edit` |
| Save | `save` |
| Cancel | `x` |
| Delete | `trash` |
| Search | `search` |
| Filter | `filter` |
| Reload | `refresh` |
| Export | `download` |
| Theme light/dark | `sun`, `moon` |

Full approved name list is versioned in [dependency inventory](../../dependencies/rhema-icons-v0.1.0.json). Use `python scripts/check_icons.py` to detect typos in literal `IconName` and `TitleIcon` assignments. Changing upstream version requires updating this inventory after checking upstream resources. This project must **never copy** the actual mask sprites, .res, Skia rasterizer, or .dcr palette resources.

See the canonical [icon system](icon-system.md) and [desktop design rules](desktop-design-system.md).
