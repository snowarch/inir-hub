# Working in the iNiR Hub (for AI agents)

You are working in the hub of [iNiR](https://github.com/snowarch/iNiR), a desktop shell for the Niri and Umbriel compositors. Every
item here (widget, component, Design, colour theme, iRiS theme, web app) is installed by people with `inir hub install` or
reaches them through `inir update`. Whatever you write runs inside their desktop shell: an item that fails to load,
loops, blocks or reaches into the rest of the shell does it on every desktop that installed it. Use this document for the public Hub contracts, independently of the coding client.

## Maintainer or contributor

These are the public Hub item and compatibility rules, for every coding client. In an Eco development
workspace, the shared Eco AGENTS.md owns session workflow, local acceptance and publication authorization.
Read the applicable family/part guide there; do not apply the external contributor restriction to authorized
maintainer work on families, shared tooling, schema or coordinated fixes. Outside Eco, contributors work on
one item and its documentation; family defects belong in issues unless maintainers authorize a family change.

## Working on a Hub item

1. Identify the real feature, its entry point and owning item. Use `CONTRIBUTING.md` and the applicable rules under
   `.claude/rules/`. For a new item, use `inir hub new <kind> <id> --author <github-handle>`; for an existing one,
   preserve its identity, authors, options, documented compatibility and working behavior.
2. Inspect the current implementation, supported family APIs, template or relevant existing consumer. The
   `hub-item` skill is for item work, not for maintaining the entire shell. Make the complete relevant correction.
3. Run `inir hub check` against the actual target base after a coherent change. Maintainer family development uses
   `inir hub check --maintainer --development --base HEAD`. Reuse unchanged evidence; repair the cause of a failing
   check, or correct a demonstrably incorrect validator at its owner. Do not install a different CLI over the
   user's active binary merely to run a check.
4. Verify the installed behavior with the affected real family and content. Prefer an isolated profile or nest for
   lifecycle, package and migration tests. Use `inir hub build` and the existing local catalogue when needed;
   do not install/remove test items in the user's own profile, reset settings or restart an unrelated shell.
   Keep the actual error and limitation visible if a behavior cannot be exercised.
5. Preserve public versions during local maintainer iteration. For a submission, version the changed item once,
   with an accurate user-facing change note. The author, permissions, hosts and source remain correct.
   `inir hub submit` is a remote action, not a default completion step; use only with explicit current consent.

After a merge, maintain the same item and its author attribution. Functional reports belong with the item authors;
platform defects belong with the base owner. New executable items and expanded permissions retain their existing
review and isolated lifecycle requirements. A clean static check is not a running test.

## What an item never does

These restrictions apply to installed extension code and ordinary item submissions. Authorized maintainers may fix the owning family or shared infrastructure; they still preserve package compatibility, privacy and security.

- **Touch anything but its own folder** and its page in `docs/<id>/`. Never `families/`, another item, `schema/`,
  `tools/`, `templates/`, `.github/`, `dist/` or these instruction files. One item per pull request.
- **Copy a file of the hub** (a family's surface, another item's code) and edit the copy. The shell ends up with two
  of one thing that drift apart. Import what a family offers items; if the public API is insufficient, report the precise gap; authorized maintainers may extend its owner.
- **Import a family's inside.** Items import the base (`qs`, `qs.services`, `qs.modules.common` and its `widgets`,
  `functions`) and only what a family offers: `qs.modules.iris.style`, `qs.modules.iris.components`,
  `qs.modules.iris.frame`, `qs.modules.waffle.looks`, `qs.modules.ii.kit` (a Design's Island face also
  `qs.modules.iris.bar.island`; a widget's iRiS desktop face also `qs.modules.iris.widgets` and its `.prism`). Everything else (`iris.state`,
  `iris.pieces`, `iris.settings`, `iris.field`, a family's bar or panels) changes with every release of that family,
  and the item then stops loading for everyone.
- **Write the person's settings or a family's state.** No `Config.setNestedValue(…)`, no `Config.options.x = …`, no
  calls that change a family's own data (its follows, its lists, its open panels). A widget's options are its
  `widget.json` `configKeys`; a component keeps its own in `Directories.pluginFile("<id>")`.
- **Answer for someone else's IPC.** Every `IpcHandler` target starts with the item's id.
- **Start the shell's binary.** Never `qs`, `quickshell` or `qs -c inir ipc call …`: on iNiR the shell runs on its
  own runtime, not a `qs` on the PATH. Reach the shell, or another item, with `["inir", "<target>", "<function>"]`.
- **Put many jobs in one file.** At most 600 lines in one file: split by job (state, each page, each
  part) so each file can be read, reviewed and fixed on its own. An item as a whole is as big as its job.
- **Install, elevate or download code.** No `pip`, `npm`, package managers or `sudo` from the item; no `curl … | sh`,
  no `eval`, no `Qt.createQmlObject`, no QML from the internet, no `atob` or `base64 -d` on hidden content. Python
  helpers use the standard library only.
- **Run while nobody looks.** No timer, process, fetch or animation while its window is closed or its face hidden.
  A widget service keeps its IPC answering; background work requires the existing explicit demand or user-enabled service contract.
- **Carry secrets or someone's content.** No API keys, tokens or client secrets in the repo (the person enters their
  own, kept in the plugin's file); nothing private in a preview. Sources are official APIs or sites whose terms allow
  the use: no scraping of sites that host films, shows, music or games without the rights to them, no DRM
  circumvention. The hub is public; a takedown removes it for everyone.
- **Declare less than it does.** `permissions` in `hub.json` match the code (`process`, `network`, `files`,
  `inject`), and `hosts` lists every host it talks to.

## When you are stuck

If a public contract prevents an item implementation, choose a supported design or identify the missing API at its owner. Do not evade security or permission checks. Maintain the same public contract in every client.

## Maintainers

Material, iRiS, Waffle, NiHiL and ANSi under `families/` change only from the hub's maintainers (CI knows who they are):
`CONTRIBUTING.md › Changing a family` holds them to more. Everyone else builds a component worn with a family.
