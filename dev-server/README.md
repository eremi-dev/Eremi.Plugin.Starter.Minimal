# 🧪 Test server for online workspaces

An offline workspace runs both halves of your plugin from your build. An **online** workspace runs the server half on an
Eremi server — and a real Eremi server never runs a plugin that is still in development. For that there is the **Eremi
test server**: the development edition of the Eremi server, on your own computer.

| | |
|---|---|
| 🔒 Reach | only this computer (`http://127.0.0.1:6100`; another port with `EREMI_DEV_SERVER_PORT`) |
| 👥 Licence | none needed: root and 3 test persons |
| 🗄️ Data | its own database, marked "development" — a real Eremi server never opens it, and the test server never opens a real one |
| 🔌 Your plugin | it runs the server half straight from your build under `Plugin/` |
| 🏷️ In Eremi | the title bar says **Development server**; it counts as a test environment |

It is never a real server: don't put real data on it, and it cannot be turned into one.

> [!TIP]
> **Short version:** in VS Code pick **Eremi + test server** and press **F5**. The first time it asks before it installs
> anything; then in Eremi choose *New workspace → Online →* `http://127.0.0.1:6100` and enter the setup code it printed.

## ▶️ Start it

- **VS Code:** pick **Eremi + test server** in *Run and Debug* and press **F5**. Before Eremi starts it stops the test
  server, builds the plugin and starts the test server again with the new server half.
- **Terminal, Windows:** `powershell -NoProfile -ExecutionPolicy Bypass -File dev-server\ensure.ps1`
- **Terminal, Linux and macOS:** `sh dev-server/ensure.sh`
- **Visual Studio / Rider:** they build before any launch profile and cannot run a script first, so start from a terminal:
  `dev-server\ensure.ps1 -StartEremi` (or `ensure.sh --start-eremi`) stops the test server, builds, starts the test
  server and then Eremi with your plugin. To debug, attach to the Eremi process (Visual Studio: *Debug → Attach to
  Process*, Rider: *Run → Attach to Process*).

The script is safe to run any time: it does only what is missing. The first time it:

1. explains what will be installed and asks;
2. downloads the Eremi server for your system from the Eremi download store and checks it against Eremi's **signed**
   checksums — if the signature is missing or does not match, nothing is installed (Linux and macOS need `openssl` 1.1.1
   or newer for that check; macOS: `brew install openssl@3`);
3. runs the server's own installer in development mode — Windows: a Windows service (Windows asks for administrator
   rights) or inside WSL; Linux: a systemd service (`sudo`); macOS: a background service of your account;
4. installs PostgreSQL if your computer has none (winget, apt or Homebrew);
5. starts the test server and prints the address and a **setup code**.

Then, once, in Eremi: **New workspace → Online →** `http://127.0.0.1:6100` → the setup code → the guide creates your
administrator and a workspace on the test server.

> [!IMPORTANT]
> **It never installs anything without asking** — unless `PLUGIN-BRIEF.md` says `Set up automatically: allowed` **and**
> you confirmed that once on this computer; even then it prints every step first. The brief comes with the repository,
> so on a new computer the script first asks whether it may act on it. Only your "yes" is kept — in your user profile,
> never in the repository.

> [!NOTE]
> On Windows a running test server keeps the server half's DLL open, so a build cannot replace it. The F5 entries stop
> the test server before they build. Building another way (Visual Studio, `dotnet build`) while it runs: run
> `ensure.ps1 -BeforeBuild` first.

## ⚙️ Options

| Windows (`ensure.ps1`) | Linux / macOS (`ensure.sh`) | Does |
|---|---|---|
| `-Way service` / `-Way wsl` | — | Windows service or WSL (default: `PLUGIN-BRIEF.md`, else asked) |
| `-WslUser <name>` | — | your Linux account in WSL (never root) |
| `-Yes` | `--yes` | set up without asking, this once (still prints every step) |
| `-AskFirst` | `--ask-first` | forget this computer's confirmation of `allowed`: ask again before installing |
| `-CheckOnly` | `--check-only` | report only, change nothing |
| `-BeforeBuild` | `--before-build` | stop the test server if it runs this plugin (before a build) |
| `-StartEremi` | `--start-eremi` | stop, build, start the test server, start Eremi |
| `-Port <n>` | `--port <n>` | another port |
| `-Channel beta` | `--channel beta` | download the beta Eremi server (match your Eremi app) |

<details>
<summary><b>Exit codes of <code>-CheckOnly</code> / <code>--check-only</code></b></summary>

| Code | Meaning |
|---|---|
| `0` | ready |
| `10` | not installed |
| `11` | PostgreSQL missing or stopped |
| `12` | installed, not answering |
| `13` | something else uses the port |
| `14` | runs in WSL, Windows cannot reach it |
| `15` | runs another folder's plugins |

</details>

The test server runs **one** plugin folder at a time. Started from another plugin repository, the script asks whether to
switch it there (its data stays).

## 🗑️ Remove it

The program goes, its data and databases stay (the message says how to remove those too):

- Windows service: `"C:\Program Files\Eremi Dev Server\install.ps1" -Dev -Uninstall` in a PowerShell run as administrator
- WSL: `wsl -u root sh /opt/eremi-dev/install.sh --dev --uninstall`
- Linux: `sudo sh /opt/eremi-dev/install.sh --dev --uninstall`
- macOS: `sh "$HOME/Library/Application Support/EremiDevServer/install.sh" --dev --uninstall`
