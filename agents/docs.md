# Plugin documentation

Eremi shows a plugin's documentation inside the app, next to Eremi's own help, and offers it to coding assistants. It is
optional, but a plugin others will use should have at least the user guide.

## Where it lives

```
docs/
├─ app/{en,de}/v1.0.0/   user guide      — people who use the plugin
├─ api/{en,de}/v1.0.0/   admin guide     — administrators: permissions, settings, data, team workspaces
└─ dev/{en,de}/v1.0.0/   developer guide — only if other plugins build on yours (Flinks, regions)
```

Every folder has a `README.md` (the start page) and a `_sidebar.md` (the page list, in order):

```markdown
* [Visit Planner 📍](README.md)
* [Plan visits 🗓️](plan-visits.md)
* [Customers 👥](customers.md)
* [Questions and answers ❓](faq.md)
```

The build copies `docs/` into the plugin package. Only English and German are expected; add a language only with all
pages. `en` is the source; `de` says the same, not a shorter version.

## Propose the structure

Derive the page list from `PLUGIN-BRIEF.md` and offer it to the user before writing:

| Audience | Pages |
|---|---|
| **Users** (`app`) | `README.md`: what the plugin does, for whom, where to find it in the menu · **one page per tool**, named by the task ("Plan visits", not "VisitsView") · a page for the user-facing settings if there are several · `faq.md` with the questions the user expects |
| **Admins** (`api`) | `README.md`: what an admin decides · **Permissions**: each key, who should get it · **Settings** an admin can set or lock · **Data and privacy**: what is stored, personal data, retention, what leaves Eremi · **Connections** the plugin offers or uses (Flinks, AI functions) and why · differences between single-user and team workspaces |
| **Developers** (`dev`) | only when the plugin offers Flinks or regions: page `flinks.md` titled **Flinks** (each Flink with request/response, the connector id, an example; regions too), and `consumed-flinks.md` titled **Used Flinks** when the plugin relies on others' Flinks |

Order in the sidebar follows the order of the tools in the left-hand menu. Small plugins merge: one user page with a
section per tool is fine.

## How to write

- Task first: "To plan a visit, …" — numbered steps, the exact button and field names as they appear in the UI.
- Short sentences, plain words; explain a term the first time ([`glossary.md`](glossary.md)).
- Callouts for what really matters: `> [!NOTE]`, `> [!TIP]`, `> [!WARNING]` (data loss, privacy, irreversible actions).
- Prefer text and diagrams (` ```mermaid `) over screenshots — screenshots go stale with every theme and release.
- One emoji per heading is the house style; none in body text.
- Never document internals the user cannot see (class names, tables) in `app`; `dev` may.
- Keep the docs true: a change to a tool, setting, permission or Flink updates the matching page in both languages in
  the same change.

## Check

- Every page is listed in its `_sidebar.md`, every link resolves, `en` and `de` have the same pages.
- The plugin's tool and setting names in the docs match `Strings.csv`.
