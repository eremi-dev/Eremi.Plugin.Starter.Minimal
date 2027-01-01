# Tools, left-hand menu, colours, dashboard tiles

Everything a user can open is registered in the GUI's `Presentation/PluginCatalog.cs`, inside `Register(FrontendOptions
options)`. The host builds the menu, the dashboard and the settings from these registrations — the plugin never draws its
own navigation.

## The plugin group

One `ManagedPluginDefinition` per plugin. Its `Id` is the **tool key** that ties every tool, settings page and tile to the
plugin (enable/disable, access rights, the settings group):

```csharp
options.AddManagedPlugin(new ManagedPluginDefinition
{
    Id = "visit-planner",                              // = tool key, usually the plugin id
    Title = "Visit Planner",
    TitleResourceKey = "PluginVisitPlanner_Settings_Group_Title",
    Order = 200,
    DatabaseTables = ["VisitPlannerVisits", "VisitPlannerCustomers"],   // every table the plugin creates
});
```

## Tools

```csharp
options.AddToolView<VisitsView>(
    "visit-planner-visits",                 // stable id — never change it after release (user layouts refer to it)
    "Visits",                               // fallback title
    "calendar",                             // glyph name (Assets/Glyph/<name>.svg or an Eremi glyph)
    parentId: "visit-planner-folder",       // optional: nest under a folder
    order: 210,                             // steps of 10
    toolKey: "visit-planner",
    titleResourceKey: "PluginVisitPlanner_Tool_Visits",
    descriptionResourceKey: "PluginVisitPlanner_Tool_Visits_Description");   // optional tooltip/subtitle
```

- **One tool = one job.** A tool shows one kind of thing (visits, customers, reports). Several kinds → several tools,
  or one tool with sections (`EremiRecordView.Sections`) when they always belong to one record.
- **Folder** when the plugin has **three or more** tools, or when tools form clear groups:
  ```csharp
  options.AddNavigationFolder("visit-planner-folder", "Visit Planner", "folder",
      titleResourceKey: "PluginVisitPlanner_Folder", order: 200, toolKey: "visit-planner");
  ```
  A folder has no page of its own and disappears when none of its tools is visible. One or two tools stay at the top
  level.
- **Order:** the tool people open most comes first. Leave gaps of 10 so later tools fit in between.
- **Several at once:** `options.WithMultipleInstances("visit-planner-map")` lets a tool be open twice (two maps, two
  books). Default: once.
- **Renamed or merged a tool?** Keep the old id working: `options.AddToolAlias("old-id", "new-id")`.
- **Open another tool** (also of another plugin) through the host navigation service, never by creating its view.
  Opening another plugin's tool needs the `eremi.navigation` connector ([`flinks.md`](flinks.md)).

## Colours

```csharp
options.WithNavigationColor("visit-planner-folder", "#0EA5E9");
```

- Applies to **top-level** entries (a folder or a tool without parent): the coloured box behind the icon in the menu and
  the module card on the dashboard. Nested tools take the colour of their folder.
- **A user's own colour always wins** — the plugin colour is only the starting point.
- Propose one colour per top-level entry; a brand colour if the user has one, otherwise a clear, saturated colour that
  differs from the neighbours. Never encode meaning only in colour.
- Inside views colours come from the theme (`{DynamicResource Eremi…}`), not from this hex value.

## Dashboard tiles

```csharp
options.AddDashboardView<OpenVisitsTile>("visit-planner-open-visits", "Open visits", "calendar",
    EremiDashboardHeader.Standard,
    order: 200, titleResourceKey: "PluginVisitPlanner_Dashboard_OpenVisits",
    initialWidth: 280, initialHeight: 170, minWidth: 220, minHeight: 140);
```

- The host draws the tile (surface, border, resize). The tile's content shows **no own frame** — no card inside a card.
- The header is one of two choices (`EremiDashboardHeader`):
  - `Standard` (recommended): the host draws the header — the registered icon and title. The content shows **no own
    title**. It may add a grey subtitle and buttons on the right of the header by setting attached properties on the view
    itself; set them again whenever the data changes:

    ```csharp
    DashboardTile.SetSubtitle(this, L("PluginVisitPlanner_Dashboard_Today", "today"));  // null = no subtitle
    var add = new Button().WithAppearance(fill: FillMode.Ghost, icon: "plus");
    ToolTip.SetTip(add, L("PluginVisitPlanner_Dashboard_NewVisit", "New visit"));        // icon-only: tooltip + name
    AutomationProperties.SetName(add, L("PluginVisitPlanner_Dashboard_NewVisit", "New visit"));
    DashboardTile.SetActions(this, add);                                                 // null = no buttons
    ```

    Set texts in `OnApplyText`, so they follow a language switch. In AXAML the subtitle is
    `eremi:DashboardTile.Subtitle="…"` on the view's root.
  - `Widget`: no header — the content draws the whole tile itself, title included. Only for tiles whose design needs it.
- Content that must not shrink (a number with a label, a chart) uses the overload with a height mode:
  `EremiDashboardHeightMode.Fixed` (always the initial height) or `Auto` (as high as the content, between min and max).
- A tile is a summary with one click into the tool, not a second copy of the tool.

## Menus, commands and status items (desktop)

In layouts with a menu bar or status bar a plugin can add entries: `options.AddCommand(…)`, `options.AddMenu(…)`,
`options.AddMenuItem(…)`, `options.AddStatusItem(…)`. Commands are optional extras — every function must also be
reachable from the tool itself, because phones and the browser have no menu bar.

## Regions

`options.RegisterRegionView<TView>(regionId)` puts a small view into a host area (for example the title bar) or into a
region another plugin offers. Both sides only share the region id. Filling another plugin's region is a connector
(`provides[].regions`, [`flinks.md`](flinks.md)).

## Rules

- Ids are explicit, stable strings with the plugin id as prefix. Never generate them.
- Every title has a resource key ([`localization.md`](localization.md)).
- The host owns enable/disable and access per tool — never store or check that yourself.
