# 🌱 The plugin's projects

This folder is the plugin itself — open `Eremi.StarterMinimal.Plugin.sln` in your IDE, or press F5 in VS Code from the
repository root. Eremi loads the development build from here (see the [repository README](../README.md)).

| Project | Runs | What it holds |
|---|---|---|
| [`Eremi.StarterMinimal.Plugin.GUI`](Eremi.StarterMinimal.Plugin.GUI/README.md) | 🖥️ on every device | the screens: one placeholder page, texts, icon |
| [`Eremi.StarterMinimal.Plugin.API`](Eremi.StarterMinimal.Plugin.API/README.md) | 🛠️ offline on the device, online on the server | rules and data — empty for now |
| [`Eremi.StarterMinimal.Plugin.DTO`](Eremi.StarterMinimal.Plugin.DTO/README.md) | 📄 in both | the contract the two halves share |
| [`Eremi.StarterMinimal.Plugin.Pack`](Eremi.StarterMinimal.Plugin.Pack/README.md) | 📦 at build time | identity (`plugin.json`) and the installable package |

```text
GUI ──► DTO ◄── API        the GUI and the API never reference each other
```

`Directory.Build.props` holds the settings all four share, among them `EremiPluginName` (the plugin's folder name) and
`EremiPluginVersionMode` (the version from `plugin.json` or from git tags). A Release build writes the installable package
to `Pack/plugin-starter-minimal.zip`; `-t:PackagePlugin` on the Pack project also copies it as `plugin-starter-minimal-<version>.zip` into your
Downloads folder ([`Eremi.StarterMinimal.Plugin.Pack`](Eremi.StarterMinimal.Plugin.Pack/README.md)).
