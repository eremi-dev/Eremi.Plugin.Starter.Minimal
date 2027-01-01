# First-run setup

Use this guide when [`AGENTS.md`](../AGENTS.md) section 1 finds a fresh copy of the template (no `PLUGIN-BRIEF.md`,
template identity still in place). For an existing plugin without a brief, skip to *Existing plugin* at the end.

The goal: a short, written understanding of the plugin **before** any code exists — what it does, which tools it has,
how they appear in the menu and the settings, what others may do with it, how it looks and whether it gets
documentation. The person may be an experienced developer or someone who has never programmed; the catalogue adapts to
both.

## How to run the catalogue

- **Start with round 0** (language, way of working, depth). Everything else depends on it.
- **One round per message**, at most five numbered questions, then wait. Never send the whole catalogue.
- **Every question has a default** in brackets. "Don't know", "skip" or no answer = take the default. Partial answers
  are fine.
- **Build the catalogue from the answers.** Skip modules that do not apply (no stored data → no data questions; no
  settings → skip the settings module). Add a follow-up only when an answer opens a real decision.
- **Propose instead of asking where you can.** After the tools are known, *propose* the menu structure, colours,
  settings pages, permissions, Flinks and documentation as short tables, and ask the user to confirm or change
  them. A proposal they can accept with "yes" beats three open questions.
- **Plain words** for non-programmers ([`glossary.md`](glossary.md)); decide technical details yourself and explain them
  in one sentence.
- Switching is always allowed: "Shall we go into more detail here?" during the quick start, "Let's stop and use
  defaults" during the detailed one.
- **Repeat back** the result at the end and wait for a yes before writing files.

## Round 0 — always, in one message

Ask in the language the user wrote in:

1. **Language for our conversation:** (a) <the user's language> · (b) English, like the code and files.
   *Code, comments, file names and `PLUGIN-BRIEF.md` stay English either way.* [default: a]
2. **How do you want to work?**
   (a) **"You build, I describe"** — the AI writes the code; you say what you want and try it in Eremi. Good without
   programming experience.
   (b) **"I build, you check"** — you write the code; the AI explains, reviews ([`review.md`](review.md)) and suggests.
   (c) **Mixed** — decide per task. [default: a]
3. **How well do you already know what the plugin should do?**
   (A) roughly → **quick start**, a few questions, the AI proposes the rest ·
   (B) in detail → **detailed interview**, module by module ·
   (C) not yet → **skip** setup and explore the template first. [default: A]

If the Eremi documentation tools are not available (AGENTS.md section 1), add a fourth question to this message:

4. **Eremi's documentation for me:** "Eremi can hand its own documentation — every control, colour and contract of your
   installed version — to me. It takes one command; then you start a new chat with me."
   (a) connect it now · (b) later. [default: a]

With (a), name the command for their system and run it once they agree; the next session starts again at round 0, now
with the documentation. Do not write code for the plugin's screens before this is settled.

## Modules

`★` = also asked in the quick start. Everything else is asked only in the detailed interview; in the quick start the
agent fills it with a proposal (see *Quick start* below).

### M1 — Purpose ★
1. What should the plugin do, in one or two sentences, from the user's point of view?
2. Who uses it? (a) everyone in a workspace · (b) some roles (e.g. office, technicians) · (c) only admins [default: a]
3. *(detailed)* What is explicitly **not** part of the first version?
4. *(detailed)* Does it replace a spreadsheet or another tool? What was good or bad about it?

### M2 — Tools ★
"A *tool* is a page people open from the left-hand menu."
1. Which tools do you need? For each: a name and one sentence what it is for (e.g. "Visits — plan and record customer
   visits"). [default: one tool named after the plugin]
2. Which one do people open most? [default: the first]
3. *(detailed)* Should something appear as a tile on the start page (dashboard), e.g. "open visits today"? [default: no]
4. *(detailed)* Must a tool be open twice at the same time (two maps, two books)? [default: no]

→ **Propose the menu** ([`navigation.md`](navigation.md)): flat or one folder (folder from three tools on), order, an icon
per tool, a colour per top-level entry — as a small tree, e.g.

```
📁 Visit Planner        (#0EA5E9)
   🗓️ Visits            ← opens first
   👥 Customers
   📊 Reports
```

Ask: "Does this fit? You can change names, order, icons or colours — or give me your brand colour."

→ **Check for existing plugins** ([`reuse-plugins.md`](reuse-plugins.md)): if a tool overlaps with an Eremi plugin
(files → Documents, appointments → Scheduler, printing/PDF → Reporting, contacts → Master Data, CSV → Import & Export),
say what using it would save, which connectors would be used and what the catch is — and let the user decide before
going on.

### M3 — Data (skip if nothing is stored)
1. What does each tool store? Name the things and their important fields (e.g. "customer: name, address, phone").
2. How do they belong together? (one customer has many visits …)
3. Roughly how many after a year — dozens, thousands, more?
4. Anything sensitive: personal data, prices, health data, passwords or keys? Any import or export (CSV, another system)?

→ Translate into tables with ids and relations yourself; show them only to developers, in plain words to others
("Each visit belongs to one customer").

### M4 — Look and layout ★
1. **UI style:** (a) **Eremi style** — consistent with the rest of Eremi, works on phone, tablet, desktop and in docks out
   of the box, follows every theme *(recommended)* · (b) Eremi style with your own colours · (c) a fully own look (more
   work; still has to work on every size and in dark mode). [default: a]
2. *(detailed)* Per tool: list and form, table, cards, calendar, map or chart? [default: list and form]
3. *(detailed)* Must it work well on a phone, or is desktop enough? [default: both — Eremi adapts by itself]
4. *(detailed)* Special interactions: drag and drop, keyboard shortcuts, printing or PDF?

### M5 — Settings
"Settings are pages under *Settings → <your plugin>*. Eremi adds a *General* page there by itself (who may open which
tool)."
1. What should users or admins be able to configure? (defaults for new records, connections to outside services,
   reminders …) [default: nothing yet]
2. *(detailed)* Which of these may only an administrator change, or set for everyone?

→ **Propose the settings pages** ([`settings.md`](settings.md)) from M2/M3 and these answers: page names, order, the cards
on each page, which values an admin can lock. Example:

| Page | Cards | Who |
|---|---|---|
| Visits | Defaults · Reminders | everyone, reminders lockable by admins |
| Connection | Map service key | admins |

### M6 — People and permissions
1. Single user on one computer, a team on a server, or both? [default: both — the same code serves both]
2. Who may see, who may change, who may configure?
3. *(detailed)* Must it record who changed what and when?
4. *(detailed)* Should something happen without anyone clicking (reminders, nightly import)?
5. Does the plugin do anything **outside Eremi** by itself — send e-mails, call web services, sync with a shop or a
   cloud? Does it keep anything that belongs to this one workspace only (an access token, a registration at a provider)?
   *(Matters for copies and test environments of a workspace: those must never send or book for real.)* [default: no]

6. *(only when the answer to question 1 includes a team)* **Testing online.** "To try the plugin the way a team uses it,
   Eremi can put a small **test server** on your computer: it runs only on this computer, needs no licence key (you and 3
   test persons), keeps its own database and never touches a real Eremi server. Shall we set it up when we first test
   online?" (a) yes · (b) no, offline is enough for now [default: a for a team plugin]
7. *(if 6 is yes)* **How may it be set up?** (a) **ask me first** each time something has to be installed · (b) **allowed** —
   check and install it on its own when needed (it still shows every step) [default: a]. *(b) goes into the brief, which
   everyone who clones the repository gets — so the script still asks once per computer, in the terminal, before it acts
   on it. Tell the user so; never confirm it for them.*
   *On Windows also:* run it (a) as a **Windows service** — the simplest way · (b) inside **WSL** (Linux on Windows), if you
   work with WSL anyway — then: your Linux account name in WSL (not root) [default: a]

→ **Propose permission keys** per area: `<prefix>.<area>.read` / `.write` / `.manage`, with who should get them.

→ If question 5 (or anything later) is a yes, **classify it for workspace copies** ([`workspace-copies.md`](workspace-copies.md)):
external background work, fields not for copies, adjustments in a copy, behaviour in a test environment. In the quick
start, ask question 5 together with M2 whenever a tool sounds like it reaches outside Eremi.

### M7 — Flinks: what may others do with your plugin?
"Other plugins and the AI assistant in Eremi can use functions of your plugin — only what you offer, and only after an
administrator allows it."
1. Should the **AI assistant** be able to work with the plugin? (a) no · (b) read and search · (c) also create or change
   things (the user confirms each change) [default: a]
2. Should **other plugins** be able to read or change its data (e.g. reports, import/export, a calendar)? [default: no]
3. Does your plugin need functions of **other plugins** or of Eremi (open a customer in another plugin, store a key
   securely, send notifications)? [default: no]

→ **Propose the Flinks** ([`flinks.md`](flinks.md)) from the operations you plan: each offered function
with read/write, risk and who it is for, plus the `uses` list. Keep it narrow; offer nothing "just in case".

### M8 — Integrations and frameworks
1. Outside services (web APIs, mail, files on a server)? How do they log in? *(Keys stay on the server half.)*
2. Libraries or frameworks you want or must use (PDF, Excel, charts, parsing)? Any to avoid? *(Only permissive licences;
   nothing Eremi already brings.)*

### M9 — Documentation
1. Should the plugin get help pages inside Eremi? (a) not now · (b) a user guide · (c) user and admin guide
   (· developer guide if others build on it) [default: a; b for plugins others will use]
2. *(if yes)* In English only, or English and German? [default: both]

→ **Propose the page tree** ([`docs.md`](docs.md)) from the tools, settings, permissions and Flinks, in menu order:

```
User guide:  Overview · Plan visits · Customers · Reports · Questions and answers
Admin guide: Overview · Permissions · Settings · Data and privacy · AI functions
```

### M10 — Name and delivery ★
1. Display name (e.g. "Visit Planner"), and your company or developer name (e.g. "Contoso"). *(The agent derives the
   short id `visit-planner` and the code prefix `Contoso.VisitPlanner`.)*
2. *(detailed)* Languages of the plugin's screens [default: English and German].
3. *(detailed)* Store listing now or later? Free or paid? [default: later]
4. **Version:** "Eremi compares a plugin's version to tell an update. How do you want to keep it?"
   (a) **yourself in `plugin.json`** — you raise the number (e.g. `1.2.0`) before each release; simple, nothing to learn ·
   (b) **from git tags** — you tag a release (`v1.2.0`) and every build in between numbers itself (`1.2.1-dev.3`); good if
   you use git anyway. [default: a]
   *The agent sets `EremiPluginVersionMode` in `Plugin/Directory.Build.props` to `manual` (a) or `git` (b) during the
   rename (`agents/rename.md`).*

## Quick start (A)

1. Round 0.
2. One message with M1, M2 and M4 question 1 (the ★ questions).
3. One message with M10 — or derive the name from M1 and only ask to confirm. If the plugin is for a team (M1 question
   2 or the purpose says so), add M6 questions 6 and 7 (testing online) to this message.
4. **One proposal package** in a single message: menu tree with colours, data in plain words, settings pages,
   permissions, Flinks (default: none), documentation (default: later). Ask: "Shall I go with this? Change anything
   you like."

## Detailed interview (B)

Round 0, then M1 → M10 in order, one module per message, skipping what does not apply. Merge two small modules into
one message when both have only one or two questions left.

## Defaults when an answer is missing

Chat in the user's language · AI builds · team and single user · Eremi style · one tool with list and form
(`EremiRecordView`) · flat menu, one colour · no dashboard tile · no settings page (only the host's General page) ·
permissions `<prefix>.read` / `.write` / `.manage` · no Flinks offered or used · no outside services · screens in
English and German · no documentation or store listing yet · version kept in `plugin.json` (`manual`) · testing online:
yes for a team plugin, Windows service, **ask first** (installing on its own is never assumed — only the user says
"allowed", and each computer confirms it once in the terminal).

## Choosing the template

| Template | Use it when |
|---|---|
| **Eremi Plugin Starter** | a worked example with every part wired (tool, settings, dashboard, data, migration) to learn from or adapt |
| **Eremi Plugin Starter Minimal** (this one) | the same structure without the demo — an empty, correctly built plugin |
| **Eremi Theme Starter** | the plugin only ships a colour and size theme — no tool, no data |

If another template fits better, say so and stop; the user starts again from that repository.

## After the questions

1. **Write `PLUGIN-BRIEF.md`** (layout below). Short and factual; mark what the user did not confirm with *(assumed)*.
2. **Rename the template** with `tools/rename.cs` and the names from the brief (`agents/rename.md`); it also
   records the template in the brief and renames the git remote `origin` to `template`.
3. **Build** (`dotnet build Plugin/<Name>.Plugin.sln`) and fix what the rename broke.
4. **Propose a plan** for the first version — tables, operations, views, registrations, permissions, Flinks, each on
   its side (DTO / API / GUI) — in small steps the user can try in Eremi one by one. Ask before implementing.
   In mode "I build, you check", hand over the plan as a task list for the developer instead.
5. Replace the placeholder `HelloView` with the first real view once the plan is agreed.
6. **Show it in Eremi** after the build and after every step of the plan: tell the user to press **F5** (VS Code; the
   profile *Eremi* in Visual Studio or Rider; or `dotnet run --project Plugin/<Prefix>.Plugin.GUI`). Eremi starts with
   the plugin, asks which development plugins to load and suggests a test workspace (AGENTS.md section 5). No Eremi
   installed yet: <https://www.eremi.at/download/>.
7. **Testing online** (if the brief says yes): when the first feature with a server half works offline, offer the F5 entry
   **Eremi + test server** (or `dev-server/ensure.ps1` / `ensure.sh`); it asks before it installs anything unless the brief
   says `allowed` and the user confirmed that once on this computer. Then connect Eremi once ([`test-server.md`](test-server.md)).

## Existing plugin (no brief yet)

AGENTS.md section 1, case 3: the plugin exists, has its own identity and took over this template's guides (or never was
a template copy). The questions above would ask for what the code already says, so turn it around: **read first,
propose the brief, let the user confirm.**

1. **Read** what defines the plugin: `plugin.json` (identity, version, connectors), the contract class (operations,
   permission keys, settings keys), `Presentation/PluginCatalog.cs` (tools, menu, settings pages, tiles), the API's
   `Plugin.cs` (permissions, settings, Flinks), the `DbContext` and `Migrations/` (tables), `Localization/Strings.csv`
   (languages), `docs/` and `store/`. If the repository has its own agent notes (a `CLAUDE.md` or an older `AGENTS.md`),
   read them too — decisions recorded there belong in the brief.
2. **Ask round 0** (language, way of working) — and only what the code cannot say: purpose in the user's words, who uses
   it, what is out of scope, testing online. One message.
3. **Propose the brief** section by section in the layout below, as short tables, each value marked *(from code)* or
   *(assumed)*. The user confirms or corrects; never invent a purpose or a scope.
4. **Write `PLUGIN-BRIEF.md`.** If the plugin's own agent notes duplicate the brief or AGENTS.md now, offer to move their
   plugin-specific decisions into the brief and to shorten the notes to a pointer — ask first, they may be someone's
   working document.
5. **Do not rename anything and do not change code.** The identity of an existing plugin never changes (installations
   and data depend on it). If parts of this template are missing (`dev-server/`, newer guides, code-style rules), offer
   [`update-from-template.md`](update-from-template.md) as a separate step.

## `PLUGIN-BRIEF.md` layout

Write one value per line in *Testing online* exactly in this form (`Test online: yes`) — the test server scripts read
these lines ([`test-server.md`](test-server.md)).

```markdown
# <Display name> — plugin brief

> Written during first-run setup on <date>. Coding agents read this first; keep it current.

## Working agreement
- Chat language: … · Working mode: AI builds / developer builds, AI checks / mixed · Experience: none / some / developer

## Purpose
<two or three sentences: what, for whom, what not>

## Identity
- Display name: … · Plugin id: `…` · Namespace prefix: `…` · Permission prefix: `…`
- Screen languages: … · Workspaces: single user and/or team
- Version: kept in plugin.json (manual) / from git tags (git)
- Template: `eremi-dev/<template repository>` at commit `<short id>` (`tools/rename.cs` adds it; keeps template updates
  possible — [`update-from-template.md`](update-from-template.md))

## Menu (sidebar)
<tree: folders, tools in order, icon, colour; dashboard tiles>

## Data
| Thing (table) | Key fields | Belongs to | Notes (size, sensitivity) |
|---|---|---|---|

## Operations (server half)
| Operation | Verb | Permission | Purpose |
|---|---|---|---|

## Views (screen half)
| View | Kind (tool/settings/tile) | Shows | Layout / main controls |
|---|---|---|---|

## Settings pages
| Page | Cards | Admin-lockable values |
|---|---|---|

## Permissions
| Key | Who | Allows |
|---|---|---|

## Flinks
- Offers: <connector id — operations — read/write — risk — for whom> or "nothing"
- Uses: <connector id — reason> or "nothing"

## UI style
<Eremi style / own colours / own look, with every deviation from agents/ui-style.md>

## Integrations and libraries
- Builds on: <Eremi plugin — connector — what it saves> or "nothing" (and why not, if an overlap was found)
- <outside services, extra packages with licence — or "none">

## Workspace copies
- External background work: … · Not for copies: … · Copy handler: … · Test environment: … (or "nothing affected")

## Testing online
- Test online: yes / no
- Test server on Windows: service / wsl
- Set up automatically: ask first / allowed
- WSL account: <Linux account name, only with wsl>

## Documentation
<none yet / page tree per audience and languages>

## Out of scope for the first version
<list>

## Open questions
<list, or "none">
```
