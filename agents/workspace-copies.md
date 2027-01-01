# Workspace copies and test environments

Eremi can copy a workspace: duplicate it, turn a copy into a **test environment**, bring a test copy in line with the
original again, or prepare a copy for a beta version. A copy contains the same records with the **same ids**. That is
exactly what makes plugins dangerous in a copy: a test environment that sends the real reminder e-mails, books into the
real external accounting system or uses the original's access token does real damage.

Every plugin therefore says, through a small host contract, what must not happen or not be copied. Watch for these
cases whenever a feature is planned or built, and raise them with the user.

## Is the feature affected?

Ask these questions for every feature; any *yes* needs a decision:

| Question | Typical examples | What to do |
|---|---|---|
| Does it **act outside Eremi** without a user clicking — send, post, sync, charge? | reminder e-mails, webhook calls, syncing with an online shop, uploading to a cloud folder | mark the background work as **external** (below) |
| Does it **store something that belongs to this one workspace or device** and must not appear twice? | access tokens of an external service, a device binding, a "registered at the provider" id | mark the field or table **not for copies** |
| Must something be **adjusted in a copy** before it is used? | number ranges (invoice numbers) that must not collide with the original, a webhook URL that must point elsewhere, test banner data | write a **copy handler** |
| Should it **behave differently in a test environment**? | show "TEST" on printed documents, suppress outgoing messages, use a provider's sandbox | ask the **environment** |
| Does it **store who did something or who is responsible**? | "assigned to", "created by", an audit log with the sign-in name | mark the field as a **person** (below) |

Secrets of a plugin (its keys in the device key store) and keys of service users are never copied by Eremi itself —
nothing to do for those.

## The host contract

> These members belong to the workspace-copy feature of the Eremi plugin packages. Look them up with the documentation
> tools (`eremi_docs_search` "workspace copy") before using them. If the installed packages do not have them yet, record
> the classification from the table above in `PLUGIN-BRIEF.md` (*Workspace copies*) so it can be wired as soon as they
> are available — do not invent a replacement.

- **Background work: internal or external.** Scheduled work is registered with a reach
  (`new ScheduledWorkRegistration(...) { Reach = ScheduledReach.Internal }`): `Internal` (only touches the workspace's own
  data) or `External` (reaches outside Eremi). Without a statement it counts as **external**. External work does not run
  in a test environment, and in a copy only if the plugin has a copy handler — unless an admin releases it. Mark work as
  `Internal` only when it truly stays inside the workspace.
- **Not for copies.** A property marked `[NotForCopies]` is empty in every copy (`NULL`, or an empty text for a
  non-nullable string); the attribute on an entity class empties its whole table. Use it for tokens, device bindings and
  provider registrations. Marking a workspace as a test environment in place empties nothing.
- **Copy handler.** An `IWorkspacePluginCopyHandler` with `ApplyAsync(WorkspaceCopyContext)` runs once in the copy,
  before the plugin is loaded there for the first time; if it fails, the copy is discarded. The context says why the copy was made
  (duplicated, aligned with the original, marked as test, beta copy). The handler must be safe to run again.
- **Environment.** `IWorkspaceEnvironment` tells, read-only, whether the workspace is a test environment, whether it is a
  copy, what it was copied from and when.
- **Ids stay the same** in a copy. Never re-number records in a handler; references between plugins rely on the ids.
- **Moves are no copies.** An admin can move a workspace to another server, from a device to a server or back. Then
  nothing is emptied, the reason is `Moved`, and background work goes on at the new place only. People may have other ids
  there: mark a string property that holds a person's id from the workspace directory `[PersonId]`, one that holds a sign-in
  name `[PersonName]` — Eremi rewrites them. A person inside a longer text or JSON needs the copy handler: on `Moved` call
  `context.MapPersonId(...)` or `context.MapUserName(...)` for each value (`context.Persons` lists every pair). From a server to
  a device several people become one, so a table with one row per person needs a handler that merges them.

## How to raise it with the user

Plain words, at the moment the feature is planned:

> This reminder sends real e-mails. If someone makes a test copy of the workspace, it should not send them from there.
> I'll mark it as "reaches outside Eremi" — Eremi then switches it off in test copies by itself. OK?

Record the decisions in `PLUGIN-BRIEF.md`:

```markdown
## Workspace copies
- External background work: <name> (sends e-mails)
- Not for copies: <table.field> (shop access token)
- Copy handler: <what it adjusts, for which occasions>
- Test environment: <different behaviour, e.g. "TEST" on printouts>
- Persons: <table.field> (person id) / <table.field> (sign-in name)
```
