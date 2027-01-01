# C# style

The repository enforces most of this at build time: `.editorconfig` (rules marked `error` break the build), analysis
level `10.0-recommended`, nullable warnings as errors, documentation file on. A change is done when it builds with
**no warnings** and `dotnet format … --verify-no-changes` passes. Fix a warning instead of suppressing it.

Suppress only a false positive — a rule that cannot see why the code is right — and as narrowly as possible:
`#pragma warning disable <ids>` … `#pragma warning restore <ids>` around the lines, with a comment above that says why
(or `[SuppressMessage(…, Justification = "…")]` on one member). Never switch a rule off for the whole repository to get a
build green. A known false positive: inside an EF Core query, `string.ToLower()` is translated into SQL `LOWER()`, while
the culture and `StringComparison` overloads that CA1304, CA1311 and CA1862 ask for have no translation. Lower the
compared value outside the query (`ToLowerInvariant()`) and suppress the three rules around the query only.

## Language level (.NET 10, C# 14)

- File-scoped namespaces that match the folder path.
- `sealed` by default for classes that are not designed for inheritance; `static` for stateless helpers.
- Primary constructors for dependency injection:
  `public sealed class ListVisits(DataService data, IWorkspacePluginPermissionGuard guard) : IWorkspacePluginOperationHandler`.
- Records for wire types and values: `public sealed record VisitDto(int Id, string Title, DateOnly Day);` or with
  `init`/`required` members when there are many optional fields.
- Collection expressions (`[]`, `[..a, b]`), pattern matching (`is null`, `is { Count: > 0 }`, switch expressions),
  `ArgumentNullException.ThrowIfNull(x)`, `ArgumentException.ThrowIfNullOrWhiteSpace(s)`.
- Return `IReadOnlyList<T>` / `IReadOnlyDictionary<TKey, TValue>` from public members; accept the narrowest type you need.
- `var` when the type is obvious from the right-hand side.

## Async

- Methods that return `Task`/`ValueTask` end in `Async` and take a `CancellationToken cancellationToken = default` as
  the **last** parameter; pass it on.
- `await using` for async disposables; `using` declarations instead of nested blocks.
- No `async void` except event handlers; no sync-over-async (see [`async-ui.md`](async-ui.md)).

## Naming

- PascalCase types, members, constants; `_camelCase` private fields; camelCase locals and parameters; interfaces `I…`.
- Drop role suffixes the folder and interface already say (`ListVisits : IWorkspacePluginOperationHandler`, not
  `ListVisitsOperationHandler`). Keep `…Request`/`…Response`/`…Dto` on wire types and framework suffixes
  (`…Exception`, `…EventArgs`, `…View`).
- Operation names kebab case with the fixed verbs (`get-`, `list-`, `insert-`, `set-`, `delete-`), as constants in the
  contract class.
- Abbreviations as words: `HttpClient`, `Id`, `Url`.

## Structure

- Small methods with one purpose and guard clauses at the top; no deep nesting.
- No static mutable state. Configuration and services come through DI.
- Time from `TimeProvider` (inject it) — not `DateTime.Now` scattered through the code — so logic can be tested.
- Money as `decimal`; dates without time as `DateOnly`; stored `DateTime` values follow the plugin's database
  convention ([`database.md`](database.md)).
- Strings compared with an explicit `StringComparison`; user-visible formatting with the current culture, stored or
  exchanged values with `CultureInfo.InvariantCulture`. Matching names, keys and ids: `Ordinal` / `OrdinalIgnoreCase`.
  Sorting for display: `StringComparer.CurrentCultureIgnoreCase` (the user's alphabet; CA1309 does not apply to a
  comparer).

## Data access (API half)

- Reads: `AsNoTracking()` and project to the DTO with `Select(...)` — fetch only the columns you return.
- Filter, sort and page in the query (on the database), never after `ToListAsync()`.
- Avoid N+1 queries: load related data with one query (`Include` or a projection), not in a loop.
- One unit of work per operation: load – change – `SaveChangesAsync` once.

## Logging and errors

- `ILogger<T>` with message templates: `logger.LogInformation("Imported {Count} visits", count)` — never string
  interpolation in log calls, never secrets or personal data in logs.
- Throw specific exceptions with a sentence a user could understand when it reaches the UI. Catch only what you can
  handle; never `catch { }`.

## Comments and documentation

- Code, identifiers and comments in English.
- Comments say **why**, not what. No commented-out code, no change logs in comments.
- Public types and members get a short XML summary (the build generates the documentation file; missing summaries on
  your own public API are worth fixing even where the build does not require them).

## Tests

Business rules live in the API half, so they can be tested without a UI. When the plugin grows real rules
(calculations, state changes, permissions), add an xUnit test project next to the API project and test the data service
and handlers against SQLite in memory. Ask the user before adding it to the solution.

Name it `Plugin/<Prefix>.Plugin.Tests`: `.editorconfig` lets test method names be sentences with underscores
(`Weekly_counts_weeks_from_monday`, CA1707) in that folder only, and CI runs `dotnet test` on the solution, so the
tests are checked from their first commit.
