# Hydration tracker

A quiet, offline Material desktop widget for keeping track of the water you record.

- Log a custom amount, 250 ml or 500 ml with a click; undo the last intake of the current day. Duplicate keyboard autorepeat is ignored; the same action repeated within 300 ms is intentionally rejected.
- See the recorded total, personal goal and expected pace over your chosen tracking hours, with seven compact daily goal-progress tracks and a highlighted current day. These are comparisons to a self-selected goal, not a medical assessment.
- Open History for a native QML window with color-coded summary cards, 7/30/90-day totals, a monthly heatmap calendar, individual intakes and trends. The history follows the selected theme or Water palette. Confirm deletion of an individual intake in its day; the indexed identity is checked before modifying the journal. The navigation remains fixed while the content scrolls, and long daily lists use an independently scrolling region. Extremely high historical values are marked above capped chart scale; totals remain exact.
- The widget follows the desktop's Material theme, including the Instrument/Readout design. It does not claim iRiS, Waffle or sidebar support.
- The widget and history follow the shell language; English and Spanish catalogues are included. Clicking History again brings the same window to the current workspace. Escape cancels a pending removal or closes the history.

## Install

After maintainer acceptance and publication to the compatible Hub channel, install from Settings › Hub or:

    inir hub install hydration-tracker

The Hub may show a permission-approval prompt for the two permissions below. No separate daemon or service is required. Python 3 (standard library only) is the local journal helper; no pip, GTK, PyGObject, network, download or elevation is used. iNiR 3.2.1 is the declared minimum. The history is built with QML/Quickshell rather than launching a separate toolkit.

Enable and position the widget on the Material desktop through widget edit mode. History opens and closes on demand; it is not a permanent background process.

## Settings

| Setting | Meaning |
| --- | --- |
| Personal goal | An editable daily reference (250–5000 ml). Not a recommended intake prescription. |
| Tracking start / end | The time interval used to estimate progress against the chosen goal. |
| Custom intake | The first quick logging button (1–1000 ml); type the exact value and confirm with Enter or use the step buttons. |
| Style | Material or Instrument; global Instrument/Readout designs take precedence. |
| Accent palette | Follow iNiR by default. Optional Water (cyan) manual palette adapts its water, success and warning colors to the sampled backdrop; select in native widget settings. |
| Standard widget controls | Location, scale, opacity and appearance follow iNiR. |

## Privacy and permissions

- **process:** runs the bundled standard-library Python helper only after a person clicks log, undo or confirms removal. It never uses a network or shell command string.
- **files:** reads and writes only the item's journal, plus its lock and atomic temporary file. The journal lives in the item's own subfolder of iNiR's state-user directory (hydration-tracker/journal.json).
- No network, accounts, remote servers, telemetry or external data. History is local; it reads the journal and can remove a specific intake only after explicit confirmation. There is no import from another widget or application.
- The widget's options use iNiR's settings contract, not direct writes to the user's shell configuration. The manifest declares on-demand keyboard focus only so the custom millilitre input can receive text on enabled desktop outputs.
- Removing the item leaves the local journal and preferences available for a future reinstall; it does not delete anyone's data.

All recorded events use integer millilitres and a timestamp with local offset. Newly recorded events include an optional operation ID to make duplicate additions idempotent. The technical recording limit is 10,000 ml or 100 entries per local day; this is a data-entry safeguard, not a medical recommendation or suggested intake. Limits are enforced under the backend lock; existing outliers are neither truncated nor invalidated and remain correctable. The JSON snapshot is versioned; writes are serialized and atomically replaced, while corrupt data is never overwritten. Rapid interactions enter a short FIFO queue (up to 20 outstanding requests) and the card reports pending operations or a save error. A failed operation cancels remaining queued operations and reports how many were not saved, avoiding accidental retry duplicates. The local journal is the only supported storage.

## Development

The package has one face: Material desktop. HydrationTracker.qml owns the state, HydrationCard.qml and HydrationSettings.qml own the presentation, and the History QML pages own the separate history interface. The native Translation service reads English/Spanish strings from translations/. The helper is standard Python only:

    python3 -B -m unittest discover -s tests -v

Use synthetic records for screenshots and testing. The code and screenshot contain no personal journal, configuration or credentials. The implementation and review were AI-assisted, with native interaction tests and author feedback.

## License and dependencies

This widget's own source and documentation are licensed under the [MIT License](LICENSE), copyright (c) 2026 R4E08. The package does not bundle iNiR, Quickshell/Qt, Python, fonts, or third-party assets. It uses iNiR's existing framework and theme tokens, Quickshell/Qt runtime and Python standard library; those external projects retain their respective licenses (iNiR's shell is GPL-3.0). The preview is generated from the widget with synthetic data and a custom abstract background. MIT does not relicense those external dependencies.

Installation through the Community Hub remains subject to maintainer acceptance.
