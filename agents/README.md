# Task guides for coding agents

Step-by-step guides for recurring tasks in this plugin. They are plain Markdown and work with any coding agent; the rules
they build on are in [`../AGENTS.md`](../AGENTS.md).

| Guide | Use it to |
|---|---|
| [`first-run.md`](first-run.md) | set up a fresh copy of the template (language, way of working, question modules, proposals, `PLUGIN-BRIEF.md`), or write the brief for an existing plugin |
| `rename.md` *(fresh copy only)* | turn the template into your own plugin with `tools/rename.cs` (names, GUID, plugin id); a plugin that took over these guides later has neither |
| [`update-from-template.md`](update-from-template.md) | take over a newer version of the template without touching the plugin's own code |
| [`add-operation.md`](add-operation.md) | add a backend operation: DTO → API handler → GUI call |
| [`add-view.md`](add-view.md) | add a tool view, settings page or dashboard tile |
| [`database.md`](database.md) | add tables and write a migration that works on SQLite and PostgreSQL |
| [`localization.md`](localization.md) | add visible text and translations |
| [`navigation.md`](navigation.md) | place tools in the left-hand menu: folders, order, icons, colours, dashboard tiles, commands |
| [`settings.md`](settings.md) | add settings pages and settings an administrator can set or lock |
| [`ui-style.md`](ui-style.md) | build views in the Eremi look: responsive, cards, record views, docking, theme |
| [`async-ui.md`](async-ui.md) | load data asynchronously and lazily so the UI never blocks |
| [`flinks.md`](flinks.md) | offer functions to other plugins and the AI assistant, use theirs |
| [`reuse-plugins.md`](reuse-plugins.md) | find existing Eremi plugins that already do a feature, and tell the user what using them saves |
| [`workspace-copies.md`](workspace-copies.md) | keep features safe in workspace copies and test environments |
| [`test-server.md`](test-server.md) | test the plugin online on the local test server: set it up, start it, connect Eremi, remove it |
| [`docs.md`](docs.md) | plan and write the plugin's user, admin and developer documentation |
| [`csharp-style.md`](csharp-style.md) | write C# the way this repository expects |
| [`review.md`](review.md) | review a change against all rules (the developer's or your own) |
| [`glossary.md`](glossary.md) | explain Eremi terms in plain words to people who do not program |
