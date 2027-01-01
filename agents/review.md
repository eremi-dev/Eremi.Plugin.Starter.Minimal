# Review a change

Use this checklist when `PLUGIN-BRIEF.md` says the developer writes the code and you check it (working mode **"I build,
you check"**), and before you call your own work finished in any mode.

## How to review

- Read the whole change (`git diff`, new files included) before commenting.
- Report findings ordered by weight: **must fix** (breaks a rule below, a bug, a security hole) → **should fix** →
  **suggestion**. Each with file and line, what is wrong, why it matters and a concrete fix.
- In review mode do **not** rewrite the developer's code unasked. Offer the fix; apply it when they say so.
- Say what is good, too, in one line — it tells the developer which patterns to keep.
- Build and run the format check; report their result.

## Checklist

**Client and server** (AGENTS.md section 2)
- [ ] No business rule, calculation that is stored, permission decision or data access in `*.Plugin.GUI`.
- [ ] Every operation that changes data or reads sensitive data checks a permission first, with the caller from the host.
- [ ] DTO project holds only wire types and the contract class.

**Operations and data**
- [ ] Fixed verbs; names and permission keys as constants in the contract class.
- [ ] Saving an existing record sends the loaded state as basis; a conflict shows the host dialog, no silent overwrite.
- [ ] New or changed tables: one provider-neutral migration, cleaned up per [`database.md`](database.md); tables listed in
      `DatabaseTables`.
- [ ] Queries filter and page on the database, project to DTOs, use `AsNoTracking()` for reads.

**UI** ([`ui-style.md`](ui-style.md), [`async-ui.md`](async-ui.md))
- [ ] No `.Result` / `.Wait()` / `Thread.Sleep`; data loads once on first show, with cancellation and a busy indicator.
- [ ] Eremi controls instead of look-alikes; `EremiRecordView` for record lists; no card inside a card.
- [ ] Works below 600 dp and when moved between tabs and docks; subscriptions in attach/detach.
- [ ] Only theme resources for colours and sizes; every text from `Strings.csv` in both languages.
- [ ] Labels for fields, tooltips for icon buttons; secrets in password boxes.
- [ ] No Save button.

**Registration and Flinks** ([`navigation.md`](navigation.md), [`settings.md`](settings.md),
[`flinks.md`](flinks.md))
- [ ] Stable explicit ids, order in steps of 10, resource keys for titles.
- [ ] Settings pages: cards only, no header/scroll viewer/save button; admin-lockable values via managed settings.
- [ ] `plugin.json` `provides` lists exactly the reachable operations; every `uses` has a reason; refusals are handled.

**Reuse and copies** ([`reuse-plugins.md`](reuse-plugins.md), [`workspace-copies.md`](workspace-copies.md))
- [ ] No small rebuild of something an Eremi plugin already offers, unless `PLUGIN-BRIEF.md` says why.
- [ ] Background work that reaches outside Eremi is external; tokens and registrations are not for copies; values a copy
      must change have a copy handler.

**Security**
- [ ] No secrets in code, logs, DTOs to the GUI, or the repository. Outgoing HTTP through `EremiHttp`.
- [ ] Input from the client is validated again in the API.
- [ ] New third-party packages: permissive licence, not already provided by the host, user agreed.

**Code** ([`csharp-style.md`](csharp-style.md))
- [ ] Builds without warnings; format check passes.
- [ ] Names, async signatures with `CancellationToken`, no `async void` outside event handlers.

**Docs and brief**
- [ ] `PLUGIN-BRIEF.md`, the project READMEs and the plugin docs (if any) match the change.
