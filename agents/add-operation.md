# Add an operation (DTO → API handler → GUI call)

An operation is one round trip: the GUI sends a request, the host routes it (in-process offline, over HTTP online) to a
handler in the API half, the handler answers. Business logic lives **only** in the handler and the services behind it.

This template has no operation yet; the full template **Eremi Plugin Starter** shows a complete one (`get-text-value` / `set-text-value`:
contract class, `Services/Tools/Starter/` in the API, `Services/BackendClient.cs` in the GUI).

## Verbs

| Verb | Meaning | Operation name |
|---|---|---|
| `Get` | read one | `get-visit` |
| `List` | read many | `list-visits` |
| `Insert` | create | `insert-visit` |
| `Set` | update / upsert | `set-visit` |
| `Delete` | remove | `delete-visit` |

Handler class, operation name, request type and service method share the verb.

## Steps

1. **Contract (DTO):** add the operation name and, if new, the permission key as constants to the contract class.
2. **Request/response (DTO):** `Requests/<Verb><Thing>Request.cs`; shared records in `Models/` (keep the `Request`,
   `Response`, `Dto` suffixes). Plain data only.
3. **Handler (API):** `Services/Tools/<Tool>/<Verb><Thing>.cs` implementing `IWorkspacePluginOperationHandler` — no
   `Handler` suffix, the folder and interface say it.
   - **First** `IWorkspacePluginPermissionGuard.EnsureAsync(…)` with the permission key (for every change and every
     sensitive read).
   - Validate the request here — this is the check that counts, whatever the GUI already checked.
   - Data access through the plugin's data service; never assume a database path or an HTTP context.
4. **Register** in the API `Plugin.cs`: a new permission key with
   `options.RegisterPermission(key, name, description, level, nameKey, descriptionKey)`: `PermissionLevel.Read` to see records,
   `Edit` for everyday changes, `Manage` for settings, `Special` for anything unusual; both texts in `Strings.csv`. If people
   need it every day, add the key to the `RegisterDefaultGroup` of the job (`Staff`, `Accounting`, `Sales`, …): the server makes
   the group without members, an administrator only adds people, and plugins that use the same name share one group. Only
   `Read` and `Edit` may be in it. The handler inside `options.ConfigureServices(services => …)` with
   `services.AddScoped<IWorkspacePluginOperationHandler, <Verb><Thing>>()` (plus any new service it needs).
5. **GUI call:** add a typed method to a small client class in the GUI's `Services/` (e.g. `Services/BackendClient.cs`,
   resolved in the view with `Resolve<IWorkspacePluginOperationClient>()`) that calls
   `IWorkspacePluginOperationClient.InvokeAsync<TRequest, TResponse>(pluginId, operation, request)`; views call that
   method. No hand-written JSON, no `HttpClient`.
6. **Saving an existing record:** use `InvokeWithBasisAsync(pluginId, operation, request, basis)` with the record as the
   view loaded it; on `WorkspaceRecordConflictException` call `ShowRecordConflictAsync(conflict)` and reload only when the
   user asks. In the handler: another key than `Id` → `db.ExpectBasis(entity, …)`; record gone →
   `throw WorkspaceRecordConflict.Deleted()`.

## Check

- The operation name is the same constant on both sides.
- The handler runs in an offline and an online workspace without changes.
- A user without the permission gets a refusal from the server, not just a hidden button.
- New visible text is in `Strings.csv` ([`localization.md`](localization.md)).
