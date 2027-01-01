# 🖥️ Eremi.StarterMinimal.Plugin.GUI

The **client half** of the plugin: everything people see and touch. It runs on every device — desktop, phone and in the
browser. For now it holds one placeholder page; your first feature replaces it.

## 📁 What's inside

| File | What it does |
|---|---|
| `Plugin.cs` | the entry point: loads the texts, then calls `PluginCatalog.Register` |
| `Presentation/PluginCatalog.cs` | registers everything you can open — today the one tool `plugin-starter-minimal-hello` |
| `Presentation/Tools/HelloView.axaml(.cs)` | the placeholder page with a centered, localized greeting |
| `Localization/Strings.csv` | every visible text, English and German |
| `Assets/Glyph/plugin.svg` | the icon in the menu |
| `Properties/launchSettings.json` | the start profile *Eremi* for Visual Studio and Rider |

## 💡 Good to know

- Views derive from `EremiPluginView`, which brings localized text (`L(key, fallback)`), live language switching and
  access to Eremi's services (`Resolve<T>()`) — no boilerplate of your own.
- Colours and sizes come from the Eremi theme, so the plugin follows whatever theme the user picks.
- Eremi's packages arrive through `Eremi.Plugin.GUI.Pack` from nuget.org; the contract comes from the DTO project.
- More pages, a settings page or a dashboard tile: [`agents/add-view.md`](../../agents/add-view.md).

## ▶️ Run it

Make this project the startup project and press F5 (profile *Eremi*), or run
`dotnet run --project Plugin/Eremi.StarterMinimal.Plugin.GUI` from the repository root. That builds both halves, checks
your Eremi and starts it with the plugin — see the [repository README](../../README.md).
