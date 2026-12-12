---
name: hub-item
description: Make or change an iNiR Hub item (widget, component, Design, colour theme, iRiS theme or web app) Use for a new or changed Hub extension, not a family, shell or tooling refactor. Remote submission requires explicit consent.
---

# Making an iNiR Hub item

Use the public Hub AGENTS.md and, in Eco, the common workflow. Select the relevant steps for the requested item. Preserve the user profile and installed runtime.

## 1. Identify the item

Inspect the feature, its actual user entry, manifest and relevant family API. Decide the best supported kind and
source from CONTRIBUTING.md. Use the existing item rather than another wrapper or copy. Ask only when an essential
product decision cannot be inferred. Authorized family maintenance follows the family owner, not this skill.

## 2. Start or resume a published item

Inspect Git and the reported version. Eco maintainers use the existing development checkout or an isolated
worktree when ownership conflicts. External contributors use the current appropriate upstream branch for their
one-item PR: main for compatible established updates, prerelease for new executable items and expanded reach.
Do not switch branches, fetch unrelated repos or overwrite installed binaries as a routine precondition.

Only for a new item:

```sh
inir hub new <kind> <id> --author <github-handle>
```

For an existing item, read its manifest, docs, configuration contract and issue. Reproduce the reported version before changing it. Preserve the folder/id, registered authors, user choices and stored keys; raise versions once when preparing an authorized submission; preserve them during local maintainer iteration. Exercise the relevant clean/upgrade behavior in a disposable environment when installation or migration changes. State the actual family, compositor, runtime and version tested.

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

## 4. Check the affected contract

Run the existing `inir hub check --base <target>` after a coherent item change. Use the actual target branch,
permissions and compatibility; do not change correct code merely to satisfy a stale or incorrect validator.
For authorized maintainer family work, use the development mode described in AGENTS.md. Repeat only a relevant
failed check after correction.

## 5. Verify the real item

Build the local catalogue with `inir hub build` where package behavior matters. Install the candidate in an
isolated profile/nest using `INIR_HUB_SOURCES` pointing to that catalogue; open the real entry point, exercise
the changed behavior and inspect its logs. Preserve the live user's installed item and settings. Use the
existing UI tools and remove only the isolated test resources. If the real behavior cannot be observed, state
that limitation; do not present a static check as acceptance.

## 6. Preview

A real screenshot with nothing private in it: `inir hub preview <folder> --shot <screenshot>`. For a widget, follow
`hub-widgets.md › Preview`.

## 7. Submit only when explicitly authorized

```sh
inir hub submit <kind-folder>/<id> --base hub-upstream/main  # --dry-run does not publish
```

This command is a remote action: it checks, commits on its own branch, pushes to the person's fork and opens a pull request. Without current consent, stop at verified local changes. Fill "Tried on"
with the families, looks and states actually gone through.

The development CLI supports `submit --base` and checks the entire PR scope, including item docs. Older CLI versions without this flag: run `inir hub check --base hub-upstream/main`, commit only the item and its docs explicitly, and open a PR to upstream main. Reference the issue without closing it before the verified fix is distributed. Do not publish without the owner’s authorization.

## After review

After `inir hub check` passes, ownership and the submitted head are verified against the current item and shared contract. Eligible data themes and established-author updates merge automatically; new executable items and expanded reach need explicit acceptance into prerelease and a targeted isolated lifecycle check before stable promotion of the same package. Unrelated independent items do not force a recheck. Test the change, not every feature of the shell again. Keep functional reports with the item authors and preserve existing settings across versions. Do not reply to the reviewer inside the item's files. A later feature is a new branch and
a new pull request from current upstream, with `version` and its `changes` line raised in `hub.json` (and the native file's `version`). The item-specific issues list and author mentions remain the support channel; contributors need no repository write access to maintain their item through PRs.
