# The Eremi look: responsive, cards, docking

A plugin page runs on a 4K monitor, in a narrow dock panel, on a phone and in a browser tab — often the same page, moved
around by the user while it is open. The rules below make that work without extra code. Follow them unless
`PLUGIN-BRIEF.md` records a different UI style (see *Another look* at the end).

## 1. Use Eremi's building blocks

The GUI pack ships the Eremi control library. Use it instead of building look-alikes from borders and text blocks:

| Need | Use |
|---|---|
| Records: list to pick + form to edit | `EremiRecordView` (`Fields`, `Sections`, events `AddRequested`/`SaveRequested`/`DeleteRequested`) |
| A table | `DataGrid` with the `eremi:DataGrid.*` properties (filter row, new-row bar, column chooser) |
| Grouping on a page | `EremiCard` (`Header`, `Description`) |
| Waiting | `Preloader` (or the `IsBusy`/loading state of the control you use) |
| Questions and messages | `EremiMessageBox.ShowAsync(this, …)` with `EremiDialogActions` for the buttons |
| Validation | the field's own sentence (`EremiValidation`) + `ValidationSummary` for the whole form |
| Buttons, text tones | `eremi:Appearance.Role` / `eremi:Appearance.Tone` |
| Icons | `EremiGlyph Type="<name>"` |

Look every control up before use (AGENTS.md section 6) — the documentation shows its AXAML and members. If no control
fits, tell the user instead of building a large custom one.

## 2. Data views: list, form, table — switchable

`EremiRecordView` renders the **same data** in three layouts and switches by itself on a phone:

| Mode | Shows |
|---|---|
| `MasterForm` | a selector on top, the detail form with section tabs below |
| `SplitList` | an overview table beside the form |
| `Grid` | one editable table |
| (phone, automatic) | cards (avatar, title, one line, badge from the first three overview fields), the form pushes in |

- The view declares only `Fields` (one per value, `InOverview` for the few key columns) and `Sections` (sub-tabs such as
  "Contacts"). Form rows and table columns are generated from the same field list.
- Users switch the layout by **right-clicking a tab** (desktop). Handle `ModeChosen`, set `e.Handled = true` and save the
  choice with `IRecordPresentationPreferences.Set(viewKey, mode)`; read it back with `Get(viewKey, fallback)` when the
  view opens. View keys: `"<plugin-id>.<view>"`.
- No layout switcher in title bars or menus. Plain lists get a small icon button beside the search (table ↔ list).
- Default: `MasterForm` for few records with many fields, `SplitList` for many records, `Grid` for spreadsheet-like data.

## 3. Cards for everything that is not a record list

Overview pages, settings pages and detail panels are a vertical stack of `EremiCard`s, one per topic.

- **No card inside a card.** The outer container (host dashboard card, dock panel, `EremiCard`) owns surface, border and
  title; the content inside hides its own frame.
- Optional **grid of cards** on wide screens: a `WrapPanel` or a `Grid` that becomes a single column when narrow
  (section 4). Cards never get fixed widths that overflow a phone.

## 4. Responsive: one view for every size

- **One `.axaml` per view.** No separate phone files.
- The form factor comes from `EremiPlatform.IsMobile` (true on phones and tablets, and when the window is narrower than
  600 dp). React to `EremiPlatform.Changed` with one `ApplyFormFactor()` method: collapse two columns into one, move a side
  panel below, hide secondary columns. Subscribe in `OnAttachedToVisualTree`, unsubscribe in `OnDetachedFromVisualTree`.
- Sizes come from the layout (star rows/columns, `*`, min/max), never from fixed pixel widths of the whole view.
- Touch targets follow the theme (`EremiTouchTargetMinHeight`); every `:pointerover` look also needs a `:pressed` one —
  touch has no hover.
- A tool with its own phone navigation (list → detail without `EremiRecordView`) implements `IPluginMobilePage`
  (`MobilePageTitle`, `TryNavigateBack`) so the host's back button works.
- If a view truly cannot work on a phone, it says so in the view (one sentence) — never an empty or cut-off page.

## 5. Docking out of the box

Users arrange tools as tabs, side by side, in dock panels or in a separate window. The host **moves** a view between
places; it does not rebuild it. Therefore:

- The view fills whatever space it gets and is usable from about 320 × 240. No fixed window size, no assumptions about
  the parent.
- Subscriptions to app-wide services and data sources go in `OnAttachedToVisualTree` / `OnDetachedFromVisualTree` (state
  stays, only the subscription rests). Never rebuild the content when it is attached again.
- Expensive loading happens once per view instance (see [`async-ui.md`](async-ui.md)), not on every attach.
- No top-level `ScrollViewer` around an `EremiRecordView` or `DataGrid` — they scroll themselves.
- Dialogs open through `EremiMessageBox.ShowAsync(this, …)`: they appear over the right area, wherever the view sits.

## 6. Theme, text, accessibility

- Colours, font sizes, radii and spacing only from theme resources (`{DynamicResource Eremi…}`); in code
  `control[!Prop] = new DynamicResourceExtension("Eremi…")`. A literal cannot follow a theme or dark mode.
- Every visible text from `Localization/Strings.csv`, re-applied in `OnApplyText` ([`localization.md`](localization.md)).
- Fields name their label (`AutomationProperties.LabeledBy`), icon-only buttons have a `ToolTip.Tip`. Screen readers and
  the AI assistant read the same names.
- Secret fields (passwords, keys) use a password box; the AI never sees them. Other areas an AI must not read or operate
  get `eremi:Ai.Access="Hidden"` or `"ReadOnly"`.
- Text that people copy (ids, error messages) is a `SelectableTextBlock`.
- No Save button: fields save when they are valid. A delete is the only action that asks first.

## Another look

If the user chose a different style in the first-run setup:

- **Eremi look with own colours:** keep everything above; set the menu colour (`WithNavigationColor`) and, for a whole
  colour scheme, ship a theme (a separate theme plugin from the Eremi Theme Starter). Never hard-code brand colours in views.
- **A fully own look:** possible, but it costs more and must still keep sections 4–6 (responsive, docking, theme
  resources for at least surface and text colours so dark mode works). Record every deviation in `PLUGIN-BRIEF.md` and
  keep using `EremiRecordView`/`DataGrid` where data is shown, styled through their properties.

## Check

- Narrow the window below 600 dp: the view switches live and stays usable.
- Move the tool into a second tab, a split and back: nothing reloads, nothing is lost.
- Switch light/dark theme and the language while it is open.
