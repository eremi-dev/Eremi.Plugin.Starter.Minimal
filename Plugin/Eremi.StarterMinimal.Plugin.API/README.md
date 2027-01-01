# 🛠️ Eremi.StarterMinimal.Plugin.API

The **server half** of the plugin: its rules, permissions and data. Offline it runs inside Eremi on the user's device;
online it runs on the Eremi server for the whole team. The same code does both — only this half decides what is allowed
and what gets stored.

Right now it is **empty on purpose**: `Plugin.cs` registers nothing yet.

## 💡 Good to know

- **Eremi picks the database** — SQLite offline, PostgreSQL online. When you add data, register your `DbContext` with
  `AddWorkspacePluginDbContext<T>()`; never look at the provider or a connection string.
- Every operation **checks the permission first** (`IWorkspacePluginPermissionGuard`); the GUI only hides what this
  half would refuse anyway.
- Eremi's packages arrive through `Eremi.Plugin.API.Pack` from nuget.org; the contract comes from the DTO project.

## 🧱 Add your first feature

Step by step in [`agents/add-operation.md`](../../agents/add-operation.md) and, for tables,
[`agents/database.md`](../../agents/database.md):

1. Describe the request and response in the DTO project.
2. Add an entity and a `DbContext` (no database-specific column types) and register it.
3. Add **one** migration with `dotnet ef migrations add <Name>` — it works on SQLite **and** PostgreSQL.
4. Write the operation handler and check the permission first.

> [!NOTE]
> `dotnet ef` needs `Microsoft.EntityFrameworkCore.Design` in this project (design time only, `PrivateAssets="all"`).
> The minimal template leaves it out until you add a `DbContext`.

## ▶️ Try it

You start from the GUI project (F5 or `dotnet run --project Plugin/Eremi.StarterMinimal.Plugin.GUI`) — that builds this
project too. An **offline** workspace runs it straight from `bin/`. For an **online** workspace, use the local test
server: a real Eremi server never runs a development build. See the [repository README](../../README.md).
