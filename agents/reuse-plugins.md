# Build on existing Eremi plugins

Eremi already ships plugins that are large, deeply integrated and maintained: file storage, calendars, reports, master
data, import and export, an AI assistant, maps. Rebuilding a small version of one of them costs weeks and ends up worse
integrated. **Before planning a feature, check whether an existing plugin already does it**, and if so, tell the user
what using it would save.

## When to check

- In the first-run setup, right after the tools are known ([`first-run.md`](first-run.md), module M2).
- Whenever the user asks for a feature that sounds generic: storing or searching files, a calendar or appointments,
  printing or PDF, people/companies/addresses, importing a CSV, exporting data, AI features, a map.

## Where to look

1. **The documentation tools** of the installed Eremi (AGENTS.md section 6): `eremi_docs_search` with the feature in plain
   words ("store files", "calendar for appointments"), then `eremi_docs_read` on the plugin's pages. They cover the plugins
   installed there.
2. **The online documentation index** for every published plugin: <https://docs.eremi.org/llms.txt> — a machine-readable
   map of all pages, including each plugin's user, admin and developer guide. Fetch it, find the plugins whose
   description matches, then read their developer pages.
3. In a plugin's developer guide, look for **what it offers to other plugins**: its connectors (`provides` ids), the
   operations behind them, UI regions you can fill or embed, and its AI functions.

Use only what a plugin documents as offered. Its other operations are closed to you, and its internal code is not a
contract.

## Examples of what already exists

| You are about to build … | Look at first |
|---|---|
| a file list, upload, file search, attachments, versions | **Documents** — the workspace file store with explorer, sync and separate storage areas for other plugins (connector `documents.storage`) |
| appointments, a calendar view, reminders | **Scheduler** — calendars, series, sharing; other plugins add calendars through it |
| printing, PDF, invoices, report layouts | **Reporting** — report designer, templates, PDF; plugins provide data sources |
| customers, companies, contacts, addresses | **Master Data** |
| CSV/Excel import or export | **Import & Export** — your plugin only marks operations as import target or export source |
| "ask the AI about my data" | **AI** — offer AI functions from your plugin instead of calling a model yourself ([`flinks.md`](flinks.md)) |

Check the current list online; plugins are added over time.

## How to tell the user

When you find an overlap, say it plainly before writing code, for example:

> What you describe — storing files per customer and finding them again — is what the **Documents** plugin already does,
> with upload, folders, versions, search and sync to the computer. Using it through its storage connector would save
> building the storage, the upload screen, the search and the sync: roughly <your estimate> of work, and users get the
> file explorer they already know. Your plugin would only keep the link "file ↔ customer".
> The catch: Documents must be installed in the workspace and an administrator allows the connection once.
> Shall we build on Documents, or do you need something it cannot do?

- Name **which connectors or regions** would be used and what the user's plugin still has to do itself.
- Give an **honest estimate** of what is saved (screens, tables, sync, permissions, maintenance) and the **costs**: a
  dependency on the other plugin, the consent step, features the other plugin does not have.
- Let the user decide. Record the decision in `PLUGIN-BRIEF.md` (*Integrations*: "Builds on Documents via
  `documents.storage`" or "Own file storage, because …").

## If the user builds on another plugin

- Declare the connectors under `uses` with a reason ([`flinks.md`](flinks.md)).
- Handle the plugin being missing or the consent being refused: a short sentence in the view with what to do, never an
  error dialog or an empty page.
- Never copy its data into your own tables "to be safe" — refer to its records by id and let it stay the owner.
- Calendars and reports always go through the **Scheduler** and **Reporting** plugins. Their underlying components are
  not available to other plugins.
