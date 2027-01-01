# AGENTS.md — Eremi plugin

Instructions for coding agents working in this repository. Read this file completely before the first change.
Step-by-step guides for recurring tasks live in [`agents/`](agents/README.md); open the one that fits the task.

This repository starts as the **Eremi Plugin Starter Minimal**: a correctly structured, empty plugin — one placeholder
tool view (`Presentation/Tools/HelloView`), an empty API registration, no database, no operations — that a developer
copies and turns into their own plugin. For a worked example of every part (operations, data, settings, dashboard)
look at the full template **Eremi Plugin Starter**. It builds on its own, against the public Eremi plugin packages — no Eremi source code is needed.

---

## 1. First: is this a fresh copy of the template?

Before doing anything else, check three things:

1. **`PLUGIN-BRIEF.md` exists in the repository root** → the project has been set up. Read it first, follow it, and keep it
   up to date when the plugin's purpose or scope changes. Skip the rest of this section.
2. **No `PLUGIN-BRIEF.md`, and the template identity is still in place** (`"pluginId": "plugin-starter-minimal"` in
   `Plugin/Eremi.StarterMinimal.Plugin.Pack/plugin.json`, namespaces `Eremi.StarterMinimal.*`) → this is a fresh copy. **Offer the
   first-run setup before writing code**, in the language the user wrote in, roughly:

   > This looks like a fresh copy of the Eremi plugin template. Before I write code I'd like to ask a few questions about
   > your plugin, note the answers in `PLUGIN-BRIEF.md` and set the template up for you. Three quick things first:
   > 1. Shall we talk in <your language> or in English (like the code)?
   > 2. Do you want me to write the code while you describe and try it — or do you write it and I check?
   > 3. **A) Quick start** (a few questions, I propose the rest) · **B) Detailed interview** · **C) Skip for now**?

   Then follow [`agents/first-run.md`](agents/first-run.md): the question modules (purpose, tools, menu, data, look,
   settings, permissions, Flinks, integrations, documentation, name and version), how to turn answers into
   proposals, the `PLUGIN-BRIEF.md` layout and what happens afterwards (rename, build, first plan).

   If the user asked for something specific in the same message, still ask this once — but keep it short and offer to
   do their task right after.
3. **No `PLUGIN-BRIEF.md`, but the plugin has its own identity** (another `pluginId`, its own namespaces) → an existing
   plugin that took over this template's guides. Do not run the interview. Offer to **write the brief from the code**
   instead and let the user confirm it section by section ([`agents/first-run.md`](agents/first-run.md), *Existing
   plugin*).

**In cases 2 and 3, check the Eremi documentation tools as well** (`eremi_docs_*`, section 6). If they are not available,
offer to connect them **in the same first message**, before any code is written: without them you guess controls,
properties and theme keys. The installed Eremi is the server; for Claude Code it is one command (the path of the default
installation per system is in `.vscode/launch.json`; Eremi → *Settings → General → Documentation* shows the exact one):

```bash
claude mcp add --scope user eremi-docs -- "<path to Eremi>" --docs-mcp
```

Run it for the user only after they agree, then ask them to start a new session — an assistant loads its tools when it
starts. Other assistants: <https://docs.eremi.org/#/dev/en/v1.0.0/docs-mcp>.

### Working with the user

- **Chat language** and **working mode** are recorded in `PLUGIN-BRIEF.md` (*Working agreement*). Talk in that language;
  everything written to the repository — code, comments, file names, the brief, English docs — stays English.
- **"You build, I describe"** (the AI writes the code): work in small steps the user can try in Eremi; after each step
  build, then say in plain words what changed and how to see it. Decide technical details yourself and explain them in
  one sentence. Ask about behaviour and look, not about code.
- **"I build, you check"** (the developer writes the code): explain, answer, review with [`agents/review.md`](agents/review.md).
  Do not rewrite their code unasked — propose the change and apply it when they agree.
- **Plain words** for people who do not program: use [`agents/glossary.md`](agents/glossary.md), explain a technical term
  the first time it is needed, never expect them to choose between technical options without a recommendation.
- Whatever the mode, the rules below are not negotiable. If the user asks for something that breaks one (business logic
  in the GUI, a hard-coded colour, a blocking call), explain the rule in one sentence and offer the right way.

---

## 2. The rule that matters most: client and server are separate

An Eremi plugin is **two halves that never run in the same place by assumption**:

| | `*.Plugin.GUI` (client) | `*.Plugin.API` (server side) |
|---|---|---|
| Runs | on every client: desktop, mobile, **in the browser** (WebAssembly) | **offline**: in-process on the user's machine · **online**: on the Eremi server, for all users |
| Holds | views, layout, input handling, view-local state, localized text | **all business logic**: rules, calculations, validation that matters, data access, permissions, migrations, scheduled work |
| Trusted? | **No.** A client can be modified; anything it decides can be faked. | Yes — the only place that may decide what is allowed and what is stored. |

The two halves only talk through **operations**: the GUI sends a request DTO, the host routes it (in-process offline, over
HTTP online), the API handler answers with a response DTO. The same handler runs in both modes.

**Therefore, in `*.Plugin.GUI` never:**
- reference EF Core, a `DbContext`, SQL, or open files that hold the plugin's data;
- decide permissions (only *hide* what the server will refuse anyway — the server checks again);
- calculate, validate or transform data that will be stored or that another user relies on;
- call your own backend over raw HTTP or serialize requests by hand (use the operation client);
- keep business state that must survive a restart or be shared between users.

**And in `*.Plugin.DTO`:** only the wire contract — requests, responses, shared records, the contract class with plugin id,
operation names and permission keys. No Avalonia, no EF Core, no IO, no logic.

**Where does it go?** If the answer to any of these is *yes*, it belongs in the API:
*Would a second client need the same result? Must it hold when the user edits the client? Does it read or write stored
data? Should it run without a user (import, job, AI function)?* Input-format checks that only improve the typing
experience may live in the GUI **as well**, never instead.

Why this is strict: online, the API is the server and the GUI is just one of many clients (some of them in a browser tab);
a rule that lives only in the GUI is simply not enforced. Offline, the same code runs in one process — that is no reason to
mix it, because the same plugin must work online without changes.

---

## 3. Project layout

```
Plugin/
├─ Eremi.StarterMinimal.Plugin.DTO/    wire contract: Contract/StarterMinimalContract.cs (plugin id; add operations and
│                                      permission keys here), later Models/ and Requests/
├─ Eremi.StarterMinimal.Plugin.API/    server side: Plugin.cs (empty registration — permissions, DbContext and operation
│                                      handlers go here), later Services/Tools/<Tool>/, Services/Infrastructure/Data/, Migrations/
├─ Eremi.StarterMinimal.Plugin.GUI/    client: Plugin.cs, Presentation/PluginCatalog.cs (all registrations),
│                                      Presentation/Tools/HelloView.axaml(.cs), Localization/Strings.csv, Assets/Glyph/
├─ Eremi.StarterMinimal.Plugin.Pack/   packaging only: plugin.json (identity), PluginPackage.targets (version, local
│                                      package)
├─ Directory.Build.props               shared properties, EremiPluginName, EremiPluginVersionMode
└─ Eremi.StarterMinimal.Plugin.sln
agents/                                task guides for coding agents (this file links them)
tools/rename.cs                        renames the template to your plugin, once (agents/rename.md)
dev-server/                            ensure.ps1 / ensure.sh: set up and start the local test server for online workspaces
```
Optional, added when needed: `docs/{app,api,dev}/{en,de}/v1.0.0/` (plugin documentation shown inside Eremi: app = users,
api = admins, dev = developers) and `store/` next to `plugin.json` (store listing).

Dependencies point one way: GUI → DTO ← API. GUI and API never reference each other.

---

## 4. Rules

### Eremi packages
- Eremi contracts come **only** from the NuGet packages `Eremi.Plugin.API.Pack` (in `*.Plugin.API`) and
  `Eremi.Plugin.GUI.Pack` (in `*.Plugin.GUI`). Never reference Eremi source projects or copy Eremi assemblies.
- Both at exactly one version: `EremiPacksVersion` in `Plugin/Directory.Build.props`, referenced as
  `Version="[$(EremiPacksVersion)]"` — never a floating range. That version decides the oldest Eremi the plugin runs in
  (`minHostSurface` in the package), so raising it is the user's decision: ask, and only when their Eremi is new
  enough for it (F5 stops with EREMI1002 otherwise). The packages count their own versions, not Eremi's.
- The packs bring Avalonia, the Eremi control library and the host services. Do not add a second copy of anything the host
  already provides (Avalonia, EF Core, `Microsoft.*`, `Eremi.*`) — it breaks type identity at runtime.
- A third-party library the host does not have must ship inside the plugin; check its licence first (permissive licences
  only, e.g. MIT, Apache-2.0, BSD) and ask the user before adding it.
- Outgoing HTTP to other services (preferably from the API half) always uses the host handler:
  `new HttpClient(EremiHttp.CreateHandler())` from `Eremi.Contracts.Net` — it enforces TLS 1.2/1.3 and works in the browser.
  Never a bare `new HttpClient()`. Secrets (API keys, passwords) never go to the GUI or into logs.

### Operations (API ↔ GUI)
- Fixed verbs — handler class, operation name, request type and service method share them:
  `Get` (one) · `List` (many) · `Insert` (create) · `Set` (update/upsert) · `Delete` (remove); operation names in kebab
  case, e.g. `get-text-value`. Constants live in the contract class.
- Handlers implement `IWorkspacePluginOperationHandler` and are **transport-agnostic**: no assumptions about a local
  database path or an HTTP context.
- **Permission check first:** before any data-changing or sensitive read, call
  `IWorkspacePluginPermissionGuard.EnsureAsync(…)` with a permission key from the contract. Never build your own
  permission system; never trust a user name sent in the request — the host supplies the caller.
- GUI calls go through `IWorkspacePluginOperationClient.InvokeAsync<TRequest, TResponse>(…)`, wrapped in a small typed
  client under the GUI's `Services/` ([`agents/add-operation.md`](agents/add-operation.md)).

### Saving with a known state
- Saving an existing record sends the record **as the view loaded it** as basis:
  `InvokeWithBasisAsync(pluginId, operation, request, basis)`. If someone else saved in between, the host refuses the
  write with `WorkspaceRecordConflictException`; show `ShowRecordConflictAsync(conflict)` and reload only when the user
  chooses to — never reload or overwrite on your own.
- API side: "load – assign – save" by primary key `Id` needs nothing extra; another key → `db.ExpectBasis(entity, …)`; a
  record that disappeared → `throw WorkspaceRecordConflict.Deleted()` (never re-create it).
- After saving, the next basis is the **stored** state (reloaded or returned), not the local copy.

### Data and migrations
- Register the `DbContext` with `services.AddWorkspacePluginDbContext<TContext>()`. **The host chooses the database**
  (SQLite offline, PostgreSQL online) — never branch on the provider, parse connection strings or open raw connections.
- One data path and **one provider-neutral migration** for both databases; follow
  [`agents/database.md`](agents/database.md) after every `dotnet ef migrations add` (strip SQLite types, add both identity
  annotations, keep `timestamp without time zone`).
- Relationships are foreign keys on a surrogate id, never on a display name.
- List every table the plugin creates in `DatabaseTables` of its catalog entry.

### GUI — the Eremi look ([`agents/ui-style.md`](agents/ui-style.md))
- Views derive from `EremiPluginView`: localized text via `L(key, fallback)` (re-applied on language change in
  `OnApplyText`), host services via `Resolve<T>()`.
- Layout in `.axaml`; code-behind only loads XAML, finds controls, wires events and reacts at runtime.
- Use the Eremi controls that ship with the GUI pack instead of building look-alikes: `EremiRecordView` for records (list +
  form, switchable to table, cards on a phone), `DataGrid` with `eremi:DataGrid.*`, `EremiCard` to group content,
  `Preloader`, `EremiMessageBox`. Look a control up before using it (section 6). **No card inside a card.**
- **Responsive:** one `.axaml` per view for every size; read `EremiPlatform.IsMobile` and re-layout on
  `EremiPlatform.Changed` in one `ApplyFormFactor()`. No fixed widths for the whole view.
- **Docking:** the host moves views between tabs, splits, docks and windows without rebuilding them. A view fills any
  space it gets, subscribes to app-wide services in `OnAttachedToVisualTree`, unsubscribes in `OnDetachedFromVisualTree`
  and never reloads its data just because it was moved.
- Colours, sizes and spacing only from theme resources (`{DynamicResource Eremi…}`), never literals — users can change the
  theme at runtime.
- **No Save button:** fields save when they are valid; only deleting asks first.
- Fields name their label, icon-only buttons have a tooltip (screen readers and the AI assistant read the same names).
- Icons: put `<name>.svg` into `Assets/Glyph/` and use `EremiGlyph Type="<name>"`.
- Every visible text comes from `Localization/Strings.csv` (UTF-8, real umlauts) with stable keys
  `Plugin<Name>_<Area>_<Name>`; see [`agents/localization.md`](agents/localization.md).

### The UI never blocks ([`agents/async-ui.md`](agents/async-ui.md))
- In the browser the GUI has a single thread. **Never** `.Result`, `.Wait()`, `.GetAwaiter().GetResult()` or
  `Thread.Sleep` in GUI code; every operation call is awaited with a `CancellationToken`.
- Load lazily: build the UI in the constructor, load data on first show (once per view, cancelled on detach), sections
  when they are first opened. Show a `Preloader` where something loads; the rest stays usable.
- Large lists: the API filters, searches and pages; the view virtualizes (`ItemsSource` + a virtualizing panel) and never
  cuts lists off.

### Registration ([`agents/navigation.md`](agents/navigation.md), [`agents/settings.md`](agents/settings.md))
- Everything the user can open is registered in `Presentation/PluginCatalog.cs`: tools, menu folders and colours,
  settings pages, dashboard tiles. Ids are stable and explicit, order values step by `10`, every title has a resource key.
- Menu: one or two tools at the top level, a folder from three tools on; colours on top-level entries only (a user's own
  colour wins).
- Dashboard tiles: `EremiDashboardHeader.Standard` = the host draws icon + title, the tile shows no title of its own and
  sets `DashboardTile.SetSubtitle`/`SetActions` for the header; `Widget` = the tile draws everything itself.
- Settings: one group per plugin, pages made of `EremiCard`s, no own header, scroll viewer or save button; values an
  admin may set or lock use managed settings (`RegisterSetting` + `EremiManagedSetting`).
- The host owns enable/disable state and access per tool — never store or check it yourself.

### Flinks ([`agents/flinks.md`](agents/flinks.md))
- A plugin is closed by default. What other plugins or the AI assistant may call is offered explicitly: an operation +
  `options.RegisterFlink(…)` in the API + a `provides` connector in `plugin.json` listing exactly those operations.
  What the plugin needs from others is declared under `uses` with a reason. An administrator allows each one.
- AI functions: tags `ai.function` plus exactly one of `ai.read`, `ai.write`, `ai.outward`; small, plain answers, no
  secrets, no deletes without need.
- Offered operations check permissions like any other; code that uses a connector copes with a refusal.

### Identity, packaging, store
- `plugin.json`: a unique `guid` that never changes between versions, `pluginId` (= `PluginId` in the contract), `ids`,
  `folderName` (= `EremiPluginName` in `Plugin/Directory.Build.props`). Without `guid` and `pluginId` Eremi neither installs
  nor loads the plugin.
- **Version** (what Eremi compares to tell an update): `EremiPluginVersionMode` in `Plugin/Directory.Build.props` —
  `manual` = `"version"` in `plugin.json`, raised by hand; `git` = from tags `v<major>.<minor>.<patch>` (on the tag
  `1.2.3`, after it `1.2.4-dev.<commits>`, no tag `0.1.0-dev.<commits>`; no git → `plugin.json` with a warning). The build
  writes the version into the package's `plugin.json` only (`Plugin/Eremi.StarterMinimal.Plugin.Pack/PluginPackage.targets`);
  never stamp it by hand or in a script. A version is 2–4 numbers with an optional pre-release (`1.2.3-beta.1`).
- `store/` next to `plugin.json` (optional): `store.json`, `icon.png`, `screenshots/*.png`, `description.md`.
- Licences of paid plugins are enforced by Eremi — never add licence checks to the plugin.

### Repository
- **Standalone:** the repository builds on its own after cloning, against the Eremi packages only — never a reference
  to Eremi source code or to another plugin.
- One `README.md` per project (`.csproj`), in English.
- The Eremi packages come from nuget.org like every other package — no extra feed, account or secret.
  `.github/workflows/ci.yml` builds and checks the format on every pull request; `release.yml` — started by hand only
  (*Actions → release → Run workflow* with a tag such as `v1.0.0`; pushing a tag starts nothing) — builds the package with
  the tag's version and attaches it to a GitHub release.

### Reuse before you build ([`agents/reuse-plugins.md`](agents/reuse-plugins.md))
- Eremi already has large, deeply integrated plugins (Documents for files, Scheduler for calendars, Reporting for
  printing and PDF, Master Data, Import & Export, AI, Maps). Before building a feature that sounds generic, check what
  exists — the documentation tools (section 6) and <https://docs.eremi.org/llms.txt> — and tell the user what building on
  it would save, which connectors it takes and what the catch is. The user decides; record it in `PLUGIN-BRIEF.md`.
- Calendars and reports always go through the Scheduler and Reporting plugins; their underlying components are not
  available to other plugins.

### Workspace copies and test environments ([`agents/workspace-copies.md`](agents/workspace-copies.md))
- Workspaces can be copied, also as test environments, with the same record ids. Watch every feature for: background
  work that reaches outside Eremi (mark it external — it never runs in a test environment), data that must not appear in a
  copy (tokens, registrations — mark it not for copies), values a copy must adjust (a copy handler), and behaviour that
  differs in a test environment. Raise it with the user when the feature is planned, not after.

### Documentation ([`agents/docs.md`](agents/docs.md))
- Optional plugin docs in `docs/{app,api,dev}/{en,de}/v1.0.0/` (users, admins, developers), each with `README.md` and
  `_sidebar.md`. When they exist, a change to a tool, setting, permission or Flink updates them in both languages.

### C# style ([`agents/csharp-style.md`](agents/csharp-style.md))
- .NET 10 / C# 14: file-scoped namespaces matching the folder, `sealed` classes, primary constructors for DI, records for
  wire types, collection expressions, pattern matching. `Nullable` is on; the build treats nullable warnings as errors.
- Fix warnings instead of suppressing them; `.editorconfig` rules marked `error` break the build.
- Async methods end in `Async` and take a `CancellationToken` last; no `async void` outside event handlers.
- Drop role suffixes that the folder and interface already say (`GetTextValue : IWorkspacePluginOperationHandler`, not
  `GetTextValueOperationHandler`); keep `…Request`/`…Response`/`…Dto` on wire types and framework suffixes
  (`Exception`, `EventArgs`, …).
- Logging with `ILogger<T>` and message templates; no secrets or personal data in logs.
- Code, comments and identifiers in English. Comments explain *why*, not *what*.

---

## 5. Build, run, check

```bash
dotnet build Plugin/Eremi.StarterMinimal.Plugin.sln                    # Debug build
dotnet build Plugin/Eremi.StarterMinimal.Plugin.sln -c Release         # also writes the installable package to Plugin/Pack/
dotnet test Plugin/Eremi.StarterMinimal.Plugin.sln                        # the tests, once the plugin has a test project (CI runs them too)
dotnet format Plugin/Eremi.StarterMinimal.Plugin.sln --verify-no-changes  # the same check as CI
dotnet format Plugin/Eremi.StarterMinimal.Plugin.sln                       # fixes what the check finds
```

When the check reports `IMPORTS`, `WHITESPACE` or `ENDOFLINE` (typical after a rename, a script or a tool wrote files),
run `dotnet format` without `--verify-no-changes`; it sorts the `using` lines and settles whitespace and line endings.

A package to install by hand, named `<plugin>-<version>.zip` (VS Code task *package the plugin* does the same and asks for
the folder):

```bash
dotnet build Plugin/Eremi.StarterMinimal.Plugin.Pack/Eremi.StarterMinimal.Plugin.Pack.csproj -c Release -t:PackagePlugin                       # → Downloads
dotnet build Plugin/Eremi.StarterMinimal.Plugin.Pack/Eremi.StarterMinimal.Plugin.Pack.csproj -c Release -t:PackagePlugin -p:PluginPackageDir=<folder>
```

The last output line names the zip. Tell the user that path when they ask for a package.

Run it inside the installed Eremi straight from the build output (no copying): **F5** in VS Code, the profile *Eremi*
in Visual Studio or Rider, or

```bash
dotnet run --project Plugin/Eremi.StarterMinimal.Plugin.GUI
```

This builds both halves, checks that Eremi is installed and not older than the Eremi packages the plugin builds against
(otherwise it stops with a sentence and the download link <https://www.eremi.at/download/>), and starts Eremi with
`--eremi-dev-plugins-root "<repo>/Plugin"` — the only switch for development plugins. In Eremi, tick the plugin in the
development plugin checklist when a workspace opens, and use a workspace marked as a test environment: Eremi warns before
it loads a development build into any other workspace and offers a test copy. A **Development** badge shows while it is
loaded. Eremi installed somewhere else: README, *Run it in Eremi*.

Offline workspaces run both halves from the build output. A real Eremi server never runs the server half of a
development build — online, the plugin is tested on the **local test server** instead: the development edition of the
Eremi server on this computer. It is reachable only from this computer (`http://127.0.0.1:6100`), needs no licence key
(root and 3 test persons), keeps its own database that a real server never opens, and runs the server half straight from
`Plugin/`. It is never a real server and never holds real data. One command or the second F5 entry sets it up and starts
it:

```bash
powershell -NoProfile -ExecutionPolicy Bypass -File dev-server/ensure.ps1   # Windows
sh dev-server/ensure.sh                                                      # Linux, macOS
```

**F5 → "Eremi + test server"** in VS Code does the same before Eremi starts. The script does only what is missing and
**asks before it installs anything** (download of the Eremi server, PostgreSQL, a service) — unless `PLUGIN-BRIEF.md`
(*Testing online*) allows it **and** the user confirmed that once on this computer (the brief travels with the
repository; the script asks in the terminal and keeps the answer in the user profile), and even then it prints every
step. Never run it with `-Yes`/`--yes` on your own and never answer that question for the user: that is the user's
decision. To only look, use `-CheckOnly`/`--check-only`. In Eremi: *New workspace → Online →*
`http://127.0.0.1:6100` and the setup code the script prints. Details, Visual Studio/Rider and removal:
[`agents/test-server.md`](agents/test-server.md) and `dev-server/README.md`.

A change is finished when the solution builds without warnings, the format check passes, the checklist in
[`agents/review.md`](agents/review.md) holds, and the feature works in an offline workspace (and, when the plugin is
used online, in an online workspace on the test server), on a narrow window and after moving the tool to another tab or
dock.

---

## 6. Eremi documentation

An installed Eremi ships its documentation as a local, read-only MCP server (`Eremi --docs-mcp`, tools `eremi_docs_*`):
guides for controls and themes, the plugin pack contracts, user and admin guides — matching the installed
version. **Use it before guessing** an Eremi control, theme key or contract: `eremi_docs_search` → `eremi_docs_read`,
`eremi_docs_component` for one contract type. The full reference of the controls is not part of the documentation yet:
the **Showcase** plugin in Eremi shows every control with its AXAML — ask the user to copy the example from there.

If the tools are not available, offer to connect them **once, at the start** (section 1): Eremi → *Settings → General →
Documentation* shows the command for the installation, <https://docs.eremi.org/#/dev/en/v1.0.0/docs-mcp> explains it for
every assistant. If the user declines, use the online developer documentation — never search Eremi's assemblies for
control names instead.

---

## 7. Task guides

| Task | Guide |
|---|---|
| First-run setup, `PLUGIN-BRIEF.md` | [`agents/first-run.md`](agents/first-run.md) |
| Plain words for non-programmers | [`agents/glossary.md`](agents/glossary.md) |
| Rename the template to your plugin (`tools/rename.cs`) | [`agents/rename.md`](agents/rename.md) |
| Take over a newer version of the template | [`agents/update-from-template.md`](agents/update-from-template.md) |
| Add an operation (DTO → API handler → GUI call) | [`agents/add-operation.md`](agents/add-operation.md) |
| Add a tool view, settings page or dashboard tile | [`agents/add-view.md`](agents/add-view.md) |
| Menu: tools, folders, colours, tiles, commands | [`agents/navigation.md`](agents/navigation.md) |
| Settings pages and admin-lockable settings | [`agents/settings.md`](agents/settings.md) |
| The Eremi look: responsive, cards, docking | [`agents/ui-style.md`](agents/ui-style.md) |
| Async loading, never blocking the UI | [`agents/async-ui.md`](agents/async-ui.md) |
| Offer functions to other plugins and the AI | [`agents/flinks.md`](agents/flinks.md) |
| Build on existing Eremi plugins instead of rebuilding them | [`agents/reuse-plugins.md`](agents/reuse-plugins.md) |
| Workspace copies and test environments | [`agents/workspace-copies.md`](agents/workspace-copies.md) |
| Test online on the local test server | [`agents/test-server.md`](agents/test-server.md) |
| Add or change a table, write a migration | [`agents/database.md`](agents/database.md) |
| Visible text and translations | [`agents/localization.md`](agents/localization.md) |
| Plugin documentation | [`agents/docs.md`](agents/docs.md) |
| C# style | [`agents/csharp-style.md`](agents/csharp-style.md) |
| Review a change (also your own) | [`agents/review.md`](agents/review.md) |

---

## 8. Keep this file true

When the structure, a flow or a rule of this plugin changes, update this file, the affected project `README.md` and
`PLUGIN-BRIEF.md` in the same change. Paths named here must exist. Add new files to version control before finishing.
