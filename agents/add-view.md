# Add a tool view, settings page or dashboard tile

Views live in `*.Plugin.GUI` under `Presentation/<Area>/` and are registered in `Presentation/PluginCatalog.cs`.
The placeholder `Presentation/Tools/HelloView` shows the minimum; the full template **Eremi Plugin Starter** also has a settings page and a
dashboard tile.

## Steps

1. **Look up the controls first.** Search the Eremi documentation tools (AGENTS.md section 6) with `eremi_docs_search`
   for every Eremi control you plan to use; for its AXAML ask the user for the example in the Showcase plugin.
   Prefer Eremi's controls (`EremiRecordView` for list + form, `DataGrid` with `eremi:DataGrid.*`, pickers, chips …)
   over building your own.
2. **View:** `Presentation/<Area>/<Name>View.axaml` + `.axaml.cs`, code-behind derives from `EremiPluginView`.
   - Layout in AXAML; code-behind loads XAML, finds controls, wires events, reacts at runtime.
   - Text via `L(key, fallback)`, re-applied in `OnApplyText`.
   - Colours, sizes, spacing only via `{DynamicResource Eremi…}`.
   - Data comes from operations ([`add-operation.md`](add-operation.md)), never from a database or file.
   - Subscriptions to app-wide services in `OnAttachedToVisualTree`, removed in `OnDetachedFromVisualTree` — the host
     moves views between tabs and layouts.
   - Give input fields a label (`AutomationProperties.LabeledBy`) and icon-only buttons a tooltip; screen readers and
     AI assistants read the same names.
   - Load data asynchronously on first show, never in the constructor and never blocking ([`async-ui.md`](async-ui.md)).
   - Follow the Eremi look: record views for records, cards for the rest, one layout for every size, works in any dock
     ([`ui-style.md`](ui-style.md)). Settings pages follow [`settings.md`](settings.md).
3. **Register** in `PluginCatalog.cs` ([`navigation.md`](navigation.md)): a stable explicit id, an order in steps of `10`, a `TitleResourceKey`, the glyph;
   tables the tool owns in `DatabaseTables`. Dashboard tiles choose a height mode (`Fixed`/`Auto` with min/max) when the
   content must not shrink.
4. **Text:** title and every label into `Localization/Strings.csv` ([`localization.md`](localization.md)).

## Check

- The view opens, survives being moved to another tab and back, and switches language and theme without a restart.
- No business rule in the view: anything that decides, calculates or stores goes through an operation
  ([`add-operation.md`](add-operation.md)).
- On a narrow window (phone) the view stays usable or says why it is desktop-only.
