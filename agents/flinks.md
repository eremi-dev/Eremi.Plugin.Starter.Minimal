# Flinks: what other plugins and the AI may do with yours

By default a plugin is closed: other plugins cannot call its operations, and it cannot call theirs. Opening it is a
deliberate, narrow decision with three parts.

| Part | Where | What it does |
|---|---|---|
| **Operation** | API half | The function itself — the same handler your own GUI calls. |
| **Flink** (Function-Link) | `options.RegisterFlink(…)` in the API `Register` | Publishes one operation for others: name, description, tags, request/response schema. |
| **Connector** | `connectors` in `plugin.json` | What you **offer** (`provides`) and what you **use** (`uses`). A person (offline) or an administrator (online) allows each one before it works. |

The host checks the connector on every call across plugins, for signed-in users and for background jobs alike. Your own
GUI, your own operations, your settings and your data need no connector.

## Before you offer something

Ask, and write the answer into `PLUGIN-BRIEF.md`:

1. **Who needs it?** The AI assistant, a specific other plugin, Import & Export, reports? Offer nothing "just in case".
2. **Read or write?** Reading is low or medium risk; writing is high. Prefer offering reads.
3. **What exactly?** List the operations. A grant holds for the whole connector, so keep each connector small and
   split read and write into separate connectors.
4. **What must never leave?** Personal data, prices, secrets, encrypted fields — never in a Flink's answer unless
   that is its purpose, and then marked (`data.sensitive`).

## Offer a Flink

API half:

```csharp
options.RegisterFlink(new Flink(
    VisitPlannerContract.PluginId,
    VisitPlannerContract.Operations.ListVisits,          // the operation others invoke
    "Visits — list visits",
    "Lists the visits of a customer or a day. Needs the right to read visits.",
    ["visit-planner.visits.read"],                        // tags: by convention, the connector id
    RequestSchema: """{ "type": "object", "properties": { "CustomerId": { "type": "integer" } } }""",
    ResponseSchema: """{ "type": "object", "properties": { "Items": { "type": "array" } } }"""));
```

`plugin.json`:

```json
"connectors": {
  "uses": [],
  "provides": [
    {
      "id": "visit-planner.visits.read",
      "title": "Read visits",
      "description": "Lists visits by customer or day.",
      "translations": { "de": { "title": "Besuche lesen", "description": "Listet Besuche nach Kunde oder Tag." } },
      "risk": "low",
      "operations": ["list-visits"]
    }
  ]
}
```

- `risk`: `low`, `medium` or `high`; missing counts as `medium`. Writing to someone's data is at least `medium`.
- `title`/`description` say what you offer, for the person who decides. They live in the manifest because they are shown
  while your plugin is not loaded — `Strings.csv` cannot help there.
- The handler checks permissions exactly as for your own GUI: `IWorkspacePluginPermissionGuard.EnsureAsync(…)`. The caller
  is supplied by the host; never trust a user name in the request.
- Answers are small (cap the rows) and contain plain fields, not whole entities.

## Offer AI functions

The AI assistant in Eremi finds Flinks tagged `ai.function` plus **exactly one** risk tag: `ai.read`, `ai.write` or
`ai.outward` (sends something outside Eremi).

```csharp
options.RegisterFlink(new Flink(
    VisitPlannerContract.PluginId, "list-ai-visits", "Visits — search visits",
    "Searches visits by customer name, date or state and returns at most 50. " +
    "Use it for \"which visits are open this week\". Needs the right to read visits.",
    ["ai.function", "ai.read"],
    RequestSchema: """{ "type": "object", "properties": { "Query": { "type": "string" } } }"""));
```

and in `plugin.json` a `provides` entry with id `ai.read` (or `ai.write`) listing those operations. Rules:

- The description is written **for the model**: what it does, when to use it, which right it needs — in domain words.
- The request schema is a JSON Schema object. A declaration without a risk tag, with two, or with a broken schema is not
  offered at all.
- The user is asked before every change until they allow it permanently; `ai.write` is always shown as high risk.
- No deletes unless truly meant; prefer a reversible state change. Refuse with a clear sentence (the exception message
  reaches the model).
- Never return secrets, bank data or encrypted fields to an AI function.

## Use another plugin or a host function

Declare it under `uses` with a one-sentence `reason` (shown to the person who decides):

```json
"uses": [
  { "id": "eremi.navigation", "reason": "Open the customer in Master Data." },
  { "id": "masterdata.contacts.read", "reason": "Pick the customer for a visit." }
]
```

- Host functions are `eremi.*`, e.g. `eremi.navigation` (open another plugin's tool), `eremi.secrets` (store keys in the
  device key store), `eremi.notifications`, `eremi.settings`, `eremi.scheduled`, `eremi.network`, `eremi.files`.
- Your code must cope with **no**: the user may refuse, or the other plugin may be missing. Show a short explanation
  instead of failing.
- Partners you cannot list in advance: ask at run time with `IPluginConnectorConsent`. `"id": "*"` exists, but almost every
  administrator refuses it — do not use it to save yourself a list.

## Special tags

| Tag | Meaning |
|---|---|
| `import.target` | Import & Export may write into this operation (one grant per operation). Tag only, no `provides` entry. |
| `export.source` | Import & Export may read from this operation. Tag only. |
| `data.sensitive` | Add to an export of personal or financial data — the question is then always high risk. |

## UI regions

A plugin can offer a place in its own view where other plugins add a small view (an `EremiPluginRegion` with a region id),
or fill such a place (`options.RegisterRegionView<TView>(regionId)`). Declare the region ids in `provides[].regions`.

## Check

- `plugin.json` lists exactly the operations that are reachable, nothing more.
- Every offered operation checks permissions on the server and returns a small, plain answer.
- Refusal paths (consent missing, partner not installed) show a sentence, not an error dialog.
- The user/admin documentation says what the plugin offers and why (see [`docs.md`](docs.md)).
