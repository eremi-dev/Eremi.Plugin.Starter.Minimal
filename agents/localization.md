# Visible text and translations

Every text a user sees comes from `Plugin/<Prefix>.Plugin.GUI/Localization/Strings.csv`. No literal UI text in `.axaml`
or `.cs`.

## Rules

- The file is **UTF-8** with real characters (ä, ö, ü, ß, é …), separator `;`, header `key;en;de`. Add a column to support
  another language.
- Keys are stable and descriptive: `<Plugin>_<Area>_<Name>` (e.g. `VisitPlanner_Tool_SaveButton`). Reuse a key before
  adding a new one; never change the meaning of an existing key.
- In views read text with `L(key, fallback)` and set it in `OnApplyText`, so it changes with the language at runtime. The
  fallback mirrors the English CSV value; it is not a replacement for the CSV row.
- Titles of tools, settings pages and dashboard tiles use a `TitleResourceKey` in `PluginCatalog.cs`.
- Messages produced by the API (errors shown to the user) are returned as keys or codes the GUI translates — the server
  does not know the user's language.

## Steps

1. Add one row per key with every language column filled.
2. Reference it in code (`L(…)`) or in the catalog (`TitleResourceKey`).
3. Build and switch the language in Eremi (*Settings → General*): the text changes without a restart.

## Check

- `git grep -n 'Text="[A-Za-z]' -- '*.axaml'` shows no hard-coded labels.
- Umlauts appear correctly in Eremi, not as `Ã¤`.
