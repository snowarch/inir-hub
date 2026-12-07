---
name: hub-item
description: Make or change an iNiR Hub item (widget, component, Design, colour theme, iRiS theme or web app) from the first idea to a pull request that passes CI. Use when asked to create, port, fix, update or send one, or when `inir hub check` fails.
---

# Making an iNiR Hub item

Read `AGENTS.md` first if you have not this session. The steps below are in order; none is skipped.

## 1. Settle what it is

- Ask the person, in one message, only what you can't decide: what it shows or does, which families it is for (Material,
  iRiS, Waffle, all), and, for a feature that fetches anything, the source.
- Pick the kind (`CONTRIBUTING.md › What to make`). A change to a family itself is an issue: say so and stop.
- Before the first file, write in one line per family where a person finds it and opens it with the mouse (Material's
  desktop and sidebars, the iRiS Island, Waffle's Widgets panel, the app launcher for a component). If the kind gives it
  no such place, the kind is wrong: what people use is a widget. Never change a family or the base to fit the item.
- Check the source: an official API, or a site whose terms allow the use, with no key you would have to ship. If there is
  none, say so and stop.
- Write the plan as a short list of files, each with its one job, each under the 600-line limit (`hub-items.md › Size`).

## 2. Start or resume a published item

Inspect `git status --short` before changing branches; never discard local work. Start each new or follow-up PR from the current upstream revision, not the original PR branch or an installed package:

```sh
git fetch https://github.com/snowarch/inir-hub.git main:refs/remotes/hub-upstream/main
git switch -c <id>-<next-version> hub-upstream/main
```

New executable items and changes expanding permissions, hosts, dependencies or a web app address start from
`hub-upstream/prerelease` instead (fetch that branch from the same upstream). Use that same base for check and submit.

Only for a new item:

```sh
inir hub new <kind> <id> --author <github-handle>
```

For an existing item, read its manifest, docs, configuration contract and issue. Reproduce the reported version before changing it. Preserve the folder/id, registered authors, user choices and stored keys; raise the manifest and native versions and add a user-facing change note. Test clean installation and upgrade from a populated old profile in a disposable environment. State the actual family, compositor, runtime and version tested.

`<kind>` is `widget`, `component`, `design`, `theme`, `iris-theme` or `webapp`.

Read the template it wrote, the example of the kind (`widgets/countdown`, `components/fastfetch`, `designs/airisu`,
`themes/tidepool`, `iris-themes/moss-garden`, `webapps/excalidraw`), and the rules for what you will touch:
`.claude/rules/hub-items.md` and `hub-qml.md` always, then the rule for the kind.

## 3. Write

- Build on the template's shape. Import the shell's parts (`hub-qml.md › Imports`). Read a family's surface to learn how
  it is built; never copy it.
- Every visible string goes through `Translation.tr("…")`, every key is in `translations/en_US.json`, and every language
  you ship is complete.
- `hub.json`: honest `permissions`, every host in `hosts`, and a `summary` that says what it does.
- `README.md` and `docs/<id>/` (`docs.json` and a `<NAME>.md` page), as `hub-items.md › Files` describes.

## 4. Check, until it prints `nothing to fix`

```sh
inir hub check --base hub-upstream/main
```

Fix each error the way its message says, and run it after every round of edits. For an error you think is wrong, read the
rule in `CONTRIBUTING.md › What inir hub check holds you to` and in `AGENTS.md`. If it still blocks something that is
right, stop and tell the person to raise it in an issue. Never dodge it.

## 5. Try it running

```sh
inir hub build && INIR_HUB_SOURCES=$PWD/dist inir hub install <id>
inir restart        # components only: their panel loads at start
```

Go through it in each family it is worn with: reach it from the Hub page with the mouse, as someone who never opened a
terminal; open and close it there (IPC and keybind last, as extras); then each state the item has (empty, loading,
failed: no network, a missing program), long text, light and dark, small and large scale. Then:

```sh
inir logs --issues  # nothing new from your item
INIR_HUB_SOURCES=$PWD/dist inir hub remove <id>
```

If you can't see the screen, give the person this list and wait for what they saw. Report only what was seen.

## 6. Preview

A real screenshot with nothing private in it: `inir hub preview <folder> --shot <screenshot>`. For a widget, follow
`hub-widgets.md › Preview`.

## 7. Send

```sh
inir hub submit <kind-folder>/<id> --base hub-upstream/main  # --dry-run does not publish
```

It checks once more, commits on its own branch, pushes to the person's fork and opens the pull request. Fill "Tried on"
with the families, looks and states actually gone through.

The development CLI supports `submit --base` and checks the entire PR scope, including item docs. Older CLI versions without this flag: run `inir hub check --base hub-upstream/main`, commit only the item and its docs explicitly, and open a PR to upstream main. Reference the issue without closing it before the verified fix is distributed. Do not publish without the owner’s authorization.

## After review

After `inir hub check` passes, ownership and the exact head/base are verified. Only eligible data themes and established-author updates merge automatically on a strictly protected branch; new executable items and expanded reach need explicit acceptance into prerelease, isolated lifecycle testing of the exact served package, then maintainer promotion to stable. Make listed fixes on the same branch, check again, and wait for the applicable approval. Keep functional reports with the item authors and preserve existing settings across versions. Do not reply to the reviewer inside the item's files. A later feature is a new branch and
a new pull request from current upstream, with `version` and its `changes` line raised in `hub.json` (and the native file's `version`). The item-specific issues list and author mentions remain the support channel; contributors need no repository write access to maintain their item through PRs.
