---
paths:
  - "families/**"
---

# Families are not contributions

`families/` holds Material (`ii`), iRiS, Waffle, NiHiL and ANSi: the desktops iNiR installs wear. Only the hub's maintainers change
them, and CI refuses a pull request from anyone else that touches this folder.

- A feature for a family: build a component or a widget worn with it (`hub-components.md`, `hub-widgets.md`). Read the
  family's files to learn how its surfaces are built; never copy one into an item.
- A bug in a family: an issue with what you saw, the steps, and `inir logs --issues`.
- What items may import from a family: `hub-qml.md › Imports`. The rest of a family's folders are its inside.
- A family's look is in its `DESIGN.md`. Read it before any change to how the family looks.

## Each family looks like itself

Every surface and component a family shows is built from its own kit, tokens and idiom (`DESIGN.md`): Material's
tonal containers, iRiS's glass and squircles, Waffle's Fluent controls, NiHiL's hairlines, ANSi's character cells. Nothing generic.

- State and selection use the family's fills and elevation. No outline or accent ring added to say "on" or
  "selected"; an outline only where the family already draws one, or for keyboard focus.
- A shared base surface (`inir/modules/shared/`) takes colours and states from the family's face object, never from
  one family's tokens for all.
- Headings and captions stay neutral ink; accents mark icons and the current place, in tones of the accent, never a
  separate hue per item.
- Text is native-rendered at whole pixel sizes: never `scale` text for an effect, never switch it to curve rendering
  to hide a blur.

## A family singleton outlives a switch

A `pragma Singleton` of a family stays alive after the person picks another family, and so does everything it holds.
It declares `readonly property bool worn: Plugins.active === "<id>"` (`families/waffle/state/WaffleState.qml`), and
every `Connections` or `Binding` on a base object, and every timer, process or quantizer that runs work, waits for it
(`enabled:`, `when:`, `running:`). What must be fresh when the family comes back reloads on `onWornChanged`. A
singleton another family borrows on purpose (Material's Settings under Waffle, `settingsFrom`) counts that use in
`worn`. The family's surfaces close through its `dev.close` verb, which the base calls on every switch.

Maintainers: `CONTRIBUTING.md › Changing a family` (one change per pull request, the family's tokens and parts, every
string in every language the family ships, its page in `docs/<id>/`).

Keep the candidate version during local development. Use `inir hub check --maintainer --development --base HEAD`
for local family validation only. At publication, consolidate the changes into one minimal patch increment in
`hub.json` and `plugin.json`, with user-facing notes. Use a minor or major increment only for a deliberate release
with that scope. Never lower or reuse a published version. PR and publication checks remain strict.
