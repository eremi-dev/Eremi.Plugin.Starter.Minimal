# Tables and migrations

The plugin's tables live in the workspace database. **Eremi chooses the database:** SQLite for an offline workspace,
PostgreSQL on the server for an online one. The plugin has one data path and one set of migrations for both.

This template starts **without** a database. the full template **Eremi Plugin Starter** has the complete setup to copy from
(`Services/Infrastructure/Data/DbContext.cs`, `DataService.cs`, `DbContextFactory.cs`, `Migrations/…_Initial.cs`).

## Add the database (once)

1. In the API project add the design-time package (local tooling only):
   `<PackageReference Include="Microsoft.EntityFrameworkCore.Design" Version="10.0.*" PrivateAssets="all" />`.
2. `Services/Infrastructure/Data/DbContext.cs`: a `WorkspaceDbContext : DbContext` with your `DbSet`s, `OnModelCreating`
   (table names, keys, indexes) and the `ConfigureConventions` block of the full template that maps every `DateTime` to
   `timestamp without time zone` and strips the `Kind` on write.
3. `Services/Infrastructure/Data/DbContextFactory.cs`:
   `public sealed class DbContextFactory : DesignTimeSqliteDbContextFactory<WorkspaceDbContext>;`
4. In the API `Plugin.cs`: `options.ConfigureServices(services => services.AddWorkspacePluginDbContext<WorkspaceDbContext>());`
5. A data service in the same folder that the operation handlers use; create the initial migration as below.

## Rules

- Register the context with `services.AddWorkspacePluginDbContext<TContext>()`; never branch on the provider, never read a
  connection string, never open a raw connection.
- Relations are foreign keys on a surrogate id (`int` or `Guid`) with an index — never on a name.
- Every `DateTime` is `timestamp without time zone` (the template's `ConfigureConventions` sets this and strips the `Kind`
  on write). Use `DateTimeOffset` for an instant with offset, `DateOnly` for a date.
- List every table in `DatabaseTables` of the catalog entry.
- Only the API project touches the database. No SQL, EF Core or migrations in DTO or GUI.

## Create a migration

```bash
dotnet ef migrations add <Name> --project Plugin/<Prefix>.Plugin.API
```

The design-time factory scaffolds against SQLite, so clean up **every time**:

1. In `Up()`: remove `type: "INTEGER" | "TEXT" | "REAL" | "BLOB"` from the column definitions.
2. In the `.Designer.cs` **and** the `ModelSnapshot.cs`: remove `.HasColumnType("INTEGER" | "TEXT" | "REAL" | "BLOB")`.
   EF takes the type for an untyped column from these files — a leftover `BLOB` breaks PostgreSQL even when `Up()` looks right.
3. Give every generated identity `Id` **both** annotations:
   `.Annotation("Sqlite:Autoincrement", true)` and
   `.Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn)`
   (`using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;`). Without the second, inserts on PostgreSQL fail.
4. Keep `.HasColumnType("timestamp without time zone")` — the one store type that stays.
5. Seed rows with a fixed `Id` (`InsertData`) need a PostgreSQL-only sequence update afterwards
   (`if (migrationBuilder.IsNpgsql()) migrationBuilder.Sql("SELECT setval(…)")`) — the only raw SQL allowed.

## Check

- `git grep -n 'HasColumnType("TEXT")\|HasColumnType("BLOB")\|type: "INTEGER"' -- Plugin/*/Migrations` is empty.
- Open the plugin in an offline workspace **and** an online workspace (PostgreSQL): the tables are created, inserting and
  reading works.
