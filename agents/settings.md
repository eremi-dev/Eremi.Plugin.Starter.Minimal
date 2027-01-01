# Settings pages

Settings live under *Settings* in Eremi. Each plugin gets **one group** in the settings menu (its
`ManagedPluginDefinition`, see [`navigation.md`](navigation.md)); the plugin's pages sit inside that group.

## What the host already gives you

- A **General** page in every plugin group: who may open the plugin and each of its tools. Do not build access settings
  yourself.
- Page title, subtitle, scrolling and page width. A settings view has **no own header, no own `ScrollViewer`, no
  `MaxWidth`**.
- Saving: settings are stored the moment they change. **No Save or Cancel button**, anywhere.

## Register a page

```csharp
options.AddSettingsView<VisitSettingsView>(
    "visit-planner-settings-visits",        // stable id
    "Visits",                               // fallback title
    titleResourceKey: "PluginVisitPlanner_Settings_Visits_Title",
    toolKey: "visit-planner",               // the plugin group
    order: 210,                             // steps of 10 inside the group
    icon: "calendar",
    descriptionResourceKey: "PluginVisitPlanner_Settings_Visits_Description");  // subtitle, optional
```

- The subtitle is a short, **general** sentence about the page ("Defaults for new visits."), never a list of the
  settings on it — that goes stale with the next setting.
- `AddSettingsView<…>(…, WorkspaceConnectivityMode.Online)` shows a page only in team workspaces (e.g. server-side
  schedules).

## How to split settings into pages

Propose a structure from the tools and data, then let the user confirm:

| Plugin size | Pages |
|---|---|
| a few options | **one** page named after the plugin |
| options per tool or area | one page per area, named like the tool ("Visits", "Customers"), in the tools' order |
| admin-only options (connections, external services, schedules) | a separate page ("Connection", "Automation") after the user-facing ones |

Each page is a **stack of cards** (`EremiCard`), one card per topic. No card inside a card.

```xml
<StackPanel Spacing="{DynamicResource EremiSpacingLarge}">
  <eremi:EremiCard x:Name="DefaultsCard" Header="Defaults" Description="Used for new visits.">
    <!-- fields of this topic -->
  </eremi:EremiCard>
</StackPanel>
```

- Text tones and button roles via `eremi:Appearance.Tone` / `eremi:Appearance.Role`, never hand-set colours or sizes.
- **No explanation lines under titles.** A card's `Description`, a managed row's `Subtitle` and
  `eremi:Descriptions.Text` on any other row show as a small "?" beside the title while the pointer is on it; a click
  opens the text and a "More …" link (`MoreLink` / `eremi:Descriptions.MoreLink`, e.g.
  `"app/plugins/<your-key>/settings.md"`). Put it on the whole row and set `eremi:Descriptions.Anchor="{Binding #Label}"`.
  Keep it to one or two sentences; values, states, empty lists and notices about what leaves the computer stay visible.
  More: the developer docs page "Descriptions: the "?" on settings pages".
- A "Reset" belongs at the foot of the card it resets: a quiet text button on the right; what it restores goes in its
  `eremi:Descriptions.Text`.
- Validation: the field's own sentence under the field, plus `ValidationSummary` for errors of the whole page.

## Settings an administrator can set or lock

When an admin should be able to set a value for everyone, per group or per person, or lock it, use the host's managed
settings — never a hand-made toggle with its own storage:

1. Declare it in **both** halves (`Register(BackendOptions)` in the API and `Register(FrontendOptions)` in the GUI), so an
   online server can resolve and enforce it:
   ```csharp
   options.RegisterPermission("visit-planner.settings.manage", "Manage Visit Planner settings", "…");
   options.RegisterSetting(new EremiSettingDescriptor(
       Key: "plugin.visit-planner.reminders",
       Type: EremiSettingType.Bool,
       DefaultValue: true,
       Scope: SettingScope.Workspace,
       DisplayNameKey: "PluginVisitPlanner_Settings_Reminders",
       CategoryKey: "visit-planner",
       ManageRightKey: "visit-planner.settings.manage"));
   ```
2. Put one line into the card: `<eremi:EremiManagedSetting Key="plugin.visit-planner.reminders" />`.
3. Read the effective value with `Resolve<IEremiSettingsService>().GetBool("plugin.visit-planner.reminders")` (GUI) — it
   already includes any admin rule. The API half reads the same key from the host settings service, never from the
   request.

Keys are `plugin.<plugin-id>.<name>`. `Scope: SettingScope.Client` is a per-device preference an admin may still force;
`Workspace` belongs to the workspace and its people.

## Plugin-owned configuration

Configuration that is really data (a list of visit types, a price table) is stored by the API half in the plugin's own
tables and edited through operations — like any other data, with permissions checked on the server.

## Check

- The page has no header, no scroll viewer, no save button; every text is localized.
- It works on a phone width (cards stack, fields full width).
- Turning a setting off and on takes effect without a restart.
