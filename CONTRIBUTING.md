# Contributing to Eremi.Plugin.Starter.Minimal

Thanks for helping! This repository is a **template**: developers clone it to build their own Eremi plugin. This page
is about changes to the template itself. If you built a plugin from it, there is nothing to send back — your copy is
yours (see [LICENSE](LICENSE)).

## Before you start

- **Bugs and small fixes** (a broken build, a wrong comment, an outdated guide): open a pull request directly (link the
  issue if there is one).
- **Larger changes** (a new example, a new guide, a changed project layout, a new dependency): open an issue first. The
  template stays small on purpose — every addition is something each developer has to read and maybe delete.
- **Questions about your own plugin:** see [SUPPORT.md](SUPPORT.md).
- **Security problems:** never in a public issue — see [SECURITY.md](SECURITY.md).

## Branches

- `main` holds the current template.
- `dev` is the integration branch. **All pull requests target `dev`**; `dev` is merged into `main`.
- Fork the repository, branch from `dev` (`fix/<topic>` or `feature/<topic>`) and open the pull request against `dev`.
  Pull requests are squash-merged: the title becomes the commit message, so write it as a sentence a developer using the
  template understands.

## Build and check

You need the .NET 10 SDK — no account, no secret. The Eremi plugin packages come from nuget.org like every other package.

```bash
dotnet build Plugin/Eremi.StarterMinimal.Plugin.sln
dotnet build Plugin/Eremi.StarterMinimal.Plugin.sln -c Release    # also writes the installable package to Plugin/Pack/
dotnet build Plugin/Eremi.StarterMinimal.Plugin.Pack/Eremi.StarterMinimal.Plugin.Pack.csproj -c Release -t:PackagePlugin    # + a copy in your Downloads folder
dotnet format Plugin/Eremi.StarterMinimal.Plugin.sln --verify-no-changes
```

CI (the build and the format check on Linux and Windows) is started by a maintainer for each pull request. A pull
request is merged only when every check is green. To try the plugin in Eremi, see the
[README](README.md).

## Rules for code in this repository

- **A template, read by beginners:** every file is something a developer reads before writing their first line, and
  later changes or deletes. Keep examples small, explain *why* in comments where it is not obvious, and keep everything in English.
- **Client and server stay separate:** business logic only in `*.Plugin.API`; the GUI reaches it through operations;
  `*.Plugin.DTO` holds only the contract. [`AGENTS.md`](AGENTS.md) explains why.
- **Only the Eremi packages:** contracts come from `Eremi.Plugin.API.Pack` and `Eremi.Plugin.GUI.Pack` — never a
  reference to Eremi source code or to another plugin. The repository must build right after cloning.
- **Texts:** every visible text lives in `Localization/Strings.csv`, in English and German.
- **Code style:** follow [`.editorconfig`](.editorconfig); the build stays free of warnings — fix them, don't suppress them.
- **Keep the guides true:** a change to the structure or a rule updates [`AGENTS.md`](AGENTS.md), the affected guide in
  [`agents/`](agents/README.md), the `README.md` in the same pull request.
- **Dependencies:** every plugin built from the template inherits them, so add one only when the template cannot do
  without it. Permissive licences only; name the licence in the pull request.

## Pull request description

One topic per pull request. Describe what changes for a developer who starts from the template. The template walks you
through the checklist.

## Licence of contributions

Contributions are accepted under the [MIT licence](LICENSE) of this repository (inbound = outbound). No sign-off or
contributor agreement is needed.

## Code of conduct

Everyone taking part follows the [code of conduct](CODE_OF_CONDUCT.md).
