# Test online on the local test server

Use this guide when a feature must be tried in an **online** workspace (a team on a server), or when the user asks how to
test online. Offline workspaces run both halves of the plugin from the build output; a real Eremi server never runs the
server half of a development build. Online, the plugin is tested on the **Eremi test server** instead.

## What the test server is (say it in these words)

- The development edition of the Eremi server, **on this computer only** (`http://127.0.0.1:6100`; another port with
  `EREMI_DEV_SERVER_PORT`).
- **No licence key:** root and 3 test persons.
- **Its own database**, marked "development": a real Eremi server never opens it, and the test server never opens a real
  server's database.
- It runs the **server half straight from the build** under `Plugin/`. One plugin folder at a time.
- Eremi shows **Development server** in the title bar and treats it as a test environment.
- It is **never a real server** and cannot become one. No real data on it.

## The user's answers

`PLUGIN-BRIEF.md`, section *Testing online* (written during first-run setup, [`first-run.md`](first-run.md)):

```markdown
## Testing online
- Test online: yes
- Test server on Windows: service
- Set up automatically: ask first
- WSL account: —
```

The scripts read exactly these lines: `Test online` (yes / no), `Test server on Windows` (service / wsl), `Set up
automatically` (ask first / allowed), `WSL account` (a Linux account name, only for wsl). Keep that form when you change
the brief. Only the user decides `allowed`.

**`allowed` counts only after a confirmation on each computer.** The brief is committed, so everyone who clones the
repository gets it. The first time the script would act on `allowed`, it asks in the terminal whether this repository may
set up the test server without asking on this computer; only a "yes" there is kept, in the user's profile
(`%LOCALAPPDATA%\Eremi\dev-server\setup-allowed`, `~/.config/eremi/dev-server/setup-allowed`), never in the repository.
Without a terminal nothing is assumed. `-AskFirst` / `--ask-first` takes the confirmation back. Never answer that question
for the user or work around it with `-Yes`/`--yes`.

## Set it up and start it

| | Command |
|---|---|
| Windows | `powershell -NoProfile -ExecutionPolicy Bypass -File dev-server/ensure.ps1` |
| Linux, macOS | `sh dev-server/ensure.sh` |
| VS Code | F5 entry **Eremi + test server** (stops the test server, builds, starts it with the new build, starts Eremi) |
| Visual Studio, Rider | `dev-server/ensure.ps1 -StartEremi` / `ensure.sh --start-eremi` in a terminal, then attach the debugger to Eremi |

The script does only what is missing: check → (ask) install → start → wait until it answers → print the address and the
setup code. It **asks before it installs anything**, unless the brief says `Set up automatically: allowed`; even then it
prints every step first. Installing downloads the Eremi server from the Eremi download store (checked against its
published SHA-256 checksums, whose Ed25519 signature the script verifies with the public keys built into it — no valid
signature, no install; on Linux/macOS this needs OpenSSL 1.1.1 or newer), may install PostgreSQL (winget, apt or Homebrew) and registers a service — Windows asks for
administrator rights, Linux for `sudo`.

**Rules for you, the agent:**
- Run it in a terminal the user can see and type into. Never add `-Yes`/`--yes` unless the brief says `allowed` or the
  user just told you to install it.
- To only look, run `-CheckOnly` / `--check-only` — it changes nothing. Exit codes: `0` ready · `10` not installed ·
  `11` PostgreSQL missing or stopped · `12` installed, not answering · `13` something else uses the port · `14` runs in
  WSL, Windows cannot reach it · `15` runs another folder's plugins.
- Not installed and the user has not decided: explain the bullets above in one short paragraph and ask.

## Connect Eremi (once)

*New workspace → Online →* `http://127.0.0.1:6100` → the setup code the script printed → the guide creates the
administrator and a workspace on the test server. Later starts open that workspace like any other. Up to 3 test persons
can be created to try permissions with different people.

## After a change to the server half

The test server loads the server half when it starts. After a build it must restart to run the new code — the F5 entry
does that. On **Windows** a running test server also keeps the server half's DLL open, so a build cannot replace it:
`ensure.ps1 -BeforeBuild` stops it first (the F5 entries do that too); run `ensure.ps1` again after the build.

## Remove it

The program goes; data and databases stay (the message says how to remove them too):

| Way | Command |
|---|---|
| Windows service | `"C:\Program Files\Eremi Dev Server\install.ps1" -Dev -Uninstall` (PowerShell as administrator) |
| WSL | `wsl -u root sh /opt/eremi-dev/install.sh --dev --uninstall` |
| Linux | `sudo sh /opt/eremi-dev/install.sh --dev --uninstall` |
| macOS | `sh "$HOME/Library/Application Support/EremiDevServer/install.sh" --dev --uninstall` |
