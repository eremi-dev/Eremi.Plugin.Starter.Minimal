<!-- Pull requests target `dev`. They are squash-merged: the title becomes the commit message. -->

## What changes for a developer who starts from the template

## How it was checked

- [ ] `dotnet build` (Debug and Release) passes without warnings; `dotnet format --verify-no-changes` is clean (CI runs
      Linux and Windows)
- [ ] Tried in Eremi, in an offline and an online workspace (or: not needed, because …)
- [ ] Visible texts come from `Localization/Strings.csv` (English and German)
- [ ] `AGENTS.md`, the affected guide in `agents/`, `README.md` still describe the code
- [ ] No new dependency — or its licence is permissive and named below
- [ ] Everything in English
