# 📄 Eremi.StarterMinimal.Plugin.DTO

The **contract** between the two halves: what the GUI may ask for and what the server half answers. Both halves
reference this project, so they always agree. It holds plain data only — no screens, no database, no logic.

## 📁 What's inside

| File | What it holds |
|---|---|
| `Contract/StarterMinimalContract.cs` | the contract class — for now only `PluginId` (`plugin-starter-minimal`) |

As the plugin grows, add these folders:

| Folder | For |
|---|---|
| `Models/` | shared records |
| `Requests/` | one request per operation, named after its verb |
| `Services/` | service interfaces the server half implements |

## 💡 Good to know

- `StarterMinimalContract.PluginId` must match `pluginId` in `plugin.json`.
- Operations use a small set of verbs: `Get` (one), `List` (many), `Insert` (create), `Set` (update), `Delete`
  (remove). Operation names are kebab case, for example `get-customer`.
- Start every new feature here: define the request and response first, then the server half and the screen.
