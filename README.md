<div align="center">

# 🌱 Eremi Plugin Starter Minimal

**An empty, correctly structured plugin for [Eremi](https://eremi.org) — a clean canvas for your own idea.**

[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![.NET 10](https://img.shields.io/badge/.NET-10-512BD4?logo=dotnet&logoColor=white)](https://dotnet.microsoft.com/download/dotnet/10.0)
[![UI: Avalonia](https://img.shields.io/badge/UI-Avalonia-8B44AC)](https://avaloniaui.net)
[![Runs offline and online](https://img.shields.io/badge/Eremi-offline%20%2B%20online-0A7EA4)](#-test-it-online-optional)

</div>

Eremi is an app for teams that grows with plugins — on the desktop, on phones and in the browser. This repository is a
plugin with **everything in place and nothing in the way**: the four projects, the identity, the F5 start and one
placeholder page that says *Hello 👋*. No demo code to delete, no database you did not ask for — you decide what comes
next. Everything it needs comes from public NuGet packages: no account, no secret, no Eremi source code.

> [!TIP]
> Prefer to learn from a worked example (a saved value, a settings page, a dashboard tile, a database migration)? Use
> **Eremi Plugin Starter**. Making a colour theme? Use **Eremi Theme Starter**. The
> [templates page](https://docs.eremi.org/#/dev/en/v1.0.0/templates) compares all three.

## ✨ What you get

| | |
|---|---|
| 👋 **One placeholder tool** | a page in Eremi's menu with a localized greeting — replace it with your first feature |
| 🧱 **Client and server kept apart** | screens, server half and shared contract as separate projects from the first line — the same plugin works offline and on a server |
| 🧹 **No demo logic** | no database, no permissions, no operations yet — added when you need them |
| 🌍 **English and German** | visible texts come from one translation file |
| ▶️ **F5 starts Eremi with your plugin** | VS Code, Visual Studio, Rider or `dotnet run` — straight from the build output, with a version check |
| 🌐 **A local test server** | try the plugin the way a team uses it, on your own computer |
| 🤖 **Ready for coding assistants** | [`AGENTS.md`](AGENTS.md) and step-by-step guides in [`agents/`](agents/README.md) |
| 📦 **One-command package** | the installable zip, named with its version, straight into your Downloads folder |
| 🚢 **GitHub workflows** | build and format check, and a release by hand that attaches the installable package |

## 🚀 Quick start

1. **Install Eremi** from <https://www.eremi.at/download/> and the [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0).
2. **Get your own copy** of this repository — on GitHub with **Use this template** (a repository of your own, without
   the template's history), or:

   ```bash
   git clone https://github.com/eremi-dev/Eremi.Plugin.Starter.Minimal.git my-plugin
   ```

3. **Open the folder** in VS Code (with the C# Dev Kit extension), or open `Plugin/Eremi.StarterMinimal.Plugin.sln` in
   Visual Studio or Rider.
4. **Press F5.**
   - VS Code: *Eremi with this plugin*
   - Visual Studio / Rider: make `Eremi.StarterMinimal.Plugin.GUI` the startup project and start the profile *Eremi*
   - Terminal: `dotnet run --project Plugin/Eremi.StarterMinimal.Plugin.GUI`

Eremi opens with your plugin loaded. When you open a workspace, **tick the plugin** in the list of development plugins,
then open **Hello** in the menu. Use a workspace marked as a **test environment** — you can tick that right in the setup
guide when you create one. A **Development** badge in the title bar shows that your build is running.

> [!NOTE]
> Nothing is copied anywhere: Eremi loads both halves of the plugin straight from the build folders. Change the code,
> press F5 again, done.

5. **Make it yours** — your coding assistant does this during its first questions; by hand, one command gives the
   template your names, a new plugin id and a new identity:

   ```bash
   dotnet run tools/rename.cs -- --prefix Contoso.VisitPlanner --id visit-planner --name "Visit Planner"
   ```

   It also renames the git remote `origin` to `template`, so you never push to the template by accident. Details:
   [`agents/rename.md`](agents/rename.md).

### 🌐 Test it online (optional)

Offline workspaces run your whole plugin from the build. Once your plugin has a server half worth testing, start the
**Eremi test server** — the development edition of the Eremi server, on your own computer:

- in VS Code pick **Eremi + test server** and press F5, or
- run `powershell -NoProfile -ExecutionPolicy Bypass -File dev-server/ensure.ps1` (Windows) or
  `sh dev-server/ensure.sh` (Linux, macOS).

The first time, it explains what it would install (the Eremi server, PostgreSQL if missing, a background service) and
**asks before installing anything**. Then, once in Eremi: *New workspace → Online →* `http://127.0.0.1:6100` and the
setup code it printed.

| 🔒 Only this computer | 👥 No licence key | 🗄️ Its own database | 🧪 Never a real server |
|---|---|---|---|
| `127.0.0.1:6100` | root and 3 test persons | a real server never opens it | don't put real data on it |

Everything else — Visual Studio and Rider, all options, how to remove it — is in
[`dev-server/README.md`](dev-server/README.md).

## 🤖 Working with a coding assistant

This template is made to be built together with an AI coding assistant — also if you have never programmed.
[`AGENTS.md`](AGENTS.md) tells any assistant that reads it how an Eremi plugin works and which rules matter.

On a fresh copy the assistant **asks a few questions first** instead of writing code straight away:

1. which language you want to talk in (the code stays English),
2. whether *it* writes the code while you describe and try things, or *you* write and it checks,
3. a **quick start** (a few questions, it proposes the rest), a **detailed interview**, or skip for now.

It writes the answers to `PLUGIN-BRIEF.md`, renames the template to your plugin and then builds your first feature in
small steps you can try in Eremi.

**Connect Eremi's documentation first.** Eremi ships its own documentation for assistants — every control, theme value
and plugin contract, matching your installed version. Without it an assistant guesses. For Claude Code it is one command
(Eremi → *Settings → General → Documentation* shows it with your path filled in):

```bash
claude mcp add --scope user eremi-docs -- "<path to Eremi>" --docs-mcp
```

Other assistants (Cursor, VS Code, Claude Desktop): [Docs for your coding assistant](https://docs.eremi.org/#/dev/en/v1.0.0/docs-mcp).
The assistant offers to set it up too, when it notices the documentation is missing.

A plugin made from this template can take over later improvements of the template (guides, scripts, CI) without
touching its own code: ask your assistant, it follows [`agents/update-from-template.md`](agents/update-from-template.md).

## 🗂️ What's inside

| Folder | What it holds |
|---|---|
| [`Plugin/Eremi.StarterMinimal.Plugin.GUI`](Plugin/Eremi.StarterMinimal.Plugin.GUI/README.md) | 🖥️ the screens: the Hello page, texts, icon |
| [`Plugin/Eremi.StarterMinimal.Plugin.API`](Plugin/Eremi.StarterMinimal.Plugin.API/README.md) | 🛠️ the server half — empty, ready for your rules and data |
| [`Plugin/Eremi.StarterMinimal.Plugin.DTO`](Plugin/Eremi.StarterMinimal.Plugin.DTO/README.md) | 📄 the contract both halves share (for now: the plugin id) |
| [`Plugin/Eremi.StarterMinimal.Plugin.Pack`](Plugin/Eremi.StarterMinimal.Plugin.Pack/README.md) | 📦 the plugin's identity and the installable package |
| [`dev-server/`](dev-server/README.md) | 🌐 scripts for the local test server |
| [`agents/`](agents/README.md) | 🤖 step-by-step guides: add a page, an operation, a table, texts, … |
| `tools/` | ✏️ `rename.cs`: renames the template to your plugin, once |
| `.vscode/` · `.github/` | ▶️ F5 configurations · CI, release and dependency updates |

## 🔨 Build and ship

```bash
dotnet build Plugin/Eremi.StarterMinimal.Plugin.sln                       # build
dotnet format Plugin/Eremi.StarterMinimal.Plugin.sln --verify-no-changes  # format check (same as CI)
dotnet build Plugin/Eremi.StarterMinimal.Plugin.sln -c Release            # + installable package: Plugin/Pack/plugin-starter-minimal.zip
```

### 📦 A package to install

One command builds the zip you install in Eremi and puts it where you find it:

```bash
dotnet build Plugin/Eremi.StarterMinimal.Plugin.Pack/Eremi.StarterMinimal.Plugin.Pack.csproj -c Release -t:PackagePlugin
```

It lands in your **Downloads** folder as `plugin-starter-minimal-<version>.zip`; the last line of the output shows the full path.
Somewhere else? Add `-p:PluginPackageDir=<folder>`. In VS Code: *Terminal → Run Task… → package the plugin* asks for
the folder (leave it empty for Downloads).

### 🔢 The version

Eremi compares versions to tell an update from the installed plugin, so every package carries one. You choose where it
comes from — one line in [`Plugin/Directory.Build.props`](Plugin/Directory.Build.props):

| `EremiPluginVersionMode` | The version comes from | You do |
|---|---|---|
| `manual` *(default)* | `"version"` in `Plugin/Eremi.StarterMinimal.Plugin.Pack/plugin.json` | raise it before each release |
| `git` | your git tags: on `v1.2.3` → `1.2.3`, three commits later → `1.2.4-dev.3`, no tag yet → `0.1.0-dev.<commits>` | tag a release — nothing to edit |

The version goes into the package only; your `plugin.json` stays as it is. Without git (a zip download of the repository)
`git` falls back to `plugin.json` and says so.

### 🚀 Release on GitHub

Releases start by hand: *Actions → release → Run workflow*, with a tag such as `v1.0.0`. The workflow runs the checks,
builds the package with that version, creates the tag and attaches the zip to a GitHub release. Pushing a tag on its own
starts nothing.

> [!NOTE]
> With `manual`, raise `"version"` in `plugin.json` to the release version first — otherwise the release still uses the
> tag, but warns. With `git`, the tag *is* the version.

## ❓ FAQ and troubleshooting

<details>
<summary><b>"Eremi is not installed" (EREMI1001)</b></summary>

The build looks for Eremi in its default place: Windows `%LOCALAPPDATA%\Programs\Eremi` (also found through the
installed-apps list), macOS `/Applications/Eremi.app` or `~/Applications/Eremi`, Linux `~/.local/share/eremi` or `/opt/eremi`. A plain build only
warns; starting stops with this message and the download link.

Installed somewhere else? Set the MSBuild property `EremiAppPath` (for example in `Plugin/Directory.Build.props`) or the
environment variable `EREMI_APP_PATH` to the Eremi folder or program. For VS Code, also change `program` in
`.vscode/launch.json` and `EremiAppPath` in `.vscode/tasks.json` — both must point to the same Eremi.

</details>

<details>
<summary><b>"Your Eremi is older than the packages this plugin builds against" (EREMI1002)</b></summary>

Update Eremi from <https://www.eremi.at/download/>. The plugin builds against the newest Eremi packages, and an older
Eremi could not load it. The other way round is always fine: a newer Eremi runs an older plugin.

</details>

<details>
<summary><b>"Cannot check the version of the Eremi at …" (EREMI1003)</b></summary>

Your Eremi is an older install that does not tell its version yet. It starts anyway; if the plugin does not load,
update Eremi.

</details>

<details>
<summary><b>Eremi warns before opening my workspace</b></summary>

On purpose: a development build should not touch real data. Eremi asks every time you load a development build into a
workspace that is not a **test environment**, and offers to create a test copy. Mark the workspaces you develop in as
test environments (the setup guide offers it), and the warning stays away.

</details>

<details>
<summary><b>My online workspace does not run my plugin</b></summary>

A real Eremi server never runs the server half of a development build — that protects real teams. Use the local test
server ([Test it online](#-test-it-online-optional)). To see what is missing, run `dev-server/ensure.ps1 -CheckOnly`
(Windows) or `sh dev-server/ensure.sh --check-only`; the exit codes are listed in
[`dev-server/README.md`](dev-server/README.md).

</details>

<details>
<summary><b>Windows: the build cannot replace a DLL while the test server runs</b></summary>

A running test server keeps the server half open. The F5 entries stop it before they build. Building another way
(Visual Studio, `dotnet build`)? Run `dev-server/ensure.ps1 -BeforeBuild` first, or start everything with
`dev-server/ensure.ps1 -StartEremi` and attach the debugger to the Eremi process.

</details>

<details>
<summary><b>macOS: F5 starts Eremi, but the debugger does not stop at my breakpoints</b></summary>

The debugger works with the installed Eremi on a Mac, signed or not; Apple's hardened runtime keeps only native debuggers
out, not the .NET one. A breakpoint turns solid once Eremi has loaded your plugin: open a workspace and pick your plugin in
the development plugin picker. Start F5 from the VS Code window that has **this folder** open, so *Eremi with this plugin*
runs and not a configuration of another project. macOS may ask once for your password to allow developer tools. More in
[Debugging](https://docs.eremi.org/#/dev/en/v1.0.0/debugging).

</details>

<details>
<summary><b>How do I rename the template to my own plugin?</b></summary>

Your coding assistant does it during the first-run setup. By hand, one command —
`dotnet run tools/rename.cs -- --prefix <Company>.<Plugin> --id <plugin-id> --name "<Name>"` — renames namespaces,
folders and files, sets a fresh `guid` and your plugin id; [`agents/rename.md`](agents/rename.md) lists what is left
(texts, README, repository files).

</details>

## 📄 License

This template is released under the [MIT License](LICENSE): copy it, change it and ship your plugin under any licence you
like. The Eremi plugin packages it builds against (`Eremi.Plugin.API.Pack`, `Eremi.Plugin.GUI.Pack`) are not covered
by it — see the package licence on nuget.org.

## 🤝 Contributing

Improvements to the template itself are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Help with your own plugin:
[SUPPORT.md](SUPPORT.md) · Security: [SECURITY.md](SECURITY.md).
