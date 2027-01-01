# Plain words for Eremi terms

Use this list when you talk with someone who is not a programmer. Say the plain word, and the technical term only when
it helps them later (for example when they read the code or the documentation). The code itself always uses the
technical names.

| Say | Technical term | One-sentence explanation |
|---|---|---|
| **plugin** | plugin | An add-on for Eremi: it brings its own pages, data and settings and can be installed or removed. |
| **workspace** | workspace | One set of data in Eremi — for example "My company". A workspace is either on this computer only, or on a server for a team. |
| **on this computer** | offline workspace | Everything runs and is stored on the user's own device. |
| **on the server, for a team** | online workspace | Data lives on an Eremi server; many people work with it from their computers, phones or the browser. |
| **page** or **tool** | tool view | A page of the plugin that people open from the left-hand menu. |
| **left-hand menu** | sidebar / navigation | The list of tools on the left side of Eremi. |
| **folder in the menu** | navigation folder | A heading in the left-hand menu that groups several tools. |
| **tile** | dashboard widget | A small box on Eremi's start page (the dashboard) that shows a number, a list or a chart. |
| **settings page** | settings view | A page under *Settings* where the plugin can be configured. |
| **screen half** | GUI (client) | The part of the plugin that draws pages and reacts to clicks. It runs on every device. |
| **server half** | API | The part of the plugin that decides, calculates and stores. It runs on the server (team) or on the computer (single user). |
| **request** | operation | A question or order the screen half sends to the server half, e.g. "save this customer". |
| **permission** | permission key | A right such as "may change customers", given to people or groups by an administrator. |
| **table** | entity / database table | One kind of stored thing, e.g. "customers". Each row is one customer. |
| **database update** | migration | A small, numbered change that creates or changes tables when the plugin is installed or updated. |
| **list and form** | record view (`EremiRecordView`) | Eremi's standard way to show records: a list to pick from and a form to edit — it adapts to phone, tablet and desktop by itself. |
| **card** | card (`EremiCard`) | A framed box with a title that groups related content on a page. |
| **dock / tab** | docking | Users can arrange pages side by side, as tabs or in panels; a plugin page must work wherever it is placed. |
| **offer to others** | Flink / connector (`provides`) | A function of your plugin that other plugins or the AI assistant may use — only after an administrator allows it. |
| **use from others** | connector (`uses`) | A function of another plugin (or of Eremi itself) that your plugin wants to use. |
| **AI function** | Flink tagged `ai.function` | Something the AI assistant inside Eremi may do with your plugin, e.g. "list open orders". The user is asked before anything changes. |
| **user guide / admin guide** | `docs/app`, `docs/api` | Help pages shown inside Eremi: for the people using the plugin, and for administrators. |
| **build** | `dotnet build` | Turn the source code into the files Eremi can load, and check it for mistakes. |
| **package** | plugin package (`Plugin/Pack/`) | The finished plugin as one installable folder. |
| **version** | `version` in `plugin.json` or a git tag `v1.2.0` | The number Eremi compares to see that a package is newer than the installed plugin. |
| **theme** | theme | Colours, sizes and shapes of Eremi. Users can switch themes; a plugin page must follow them. |

## How to talk with a non-programmer

- One question at a time, in everyday words. Offer a sensible answer they can simply accept.
- Decide technical details yourself (names of classes, database columns, which control to use) and say in one sentence
  what you chose and why. Ask them only about what the plugin should **do** and how it should **look and feel**.
- After every step say what changed in words they can check in Eremi ("The menu now has a folder *Orders* with two
  pages"). Show how to open it.
- If something they want is risky or expensive (sensitive data, an outside service, a custom look), say so plainly and
  offer the simpler alternative.
