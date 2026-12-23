# iNiR Scope Light

A read-only desktop widget for iNiR. It shows established TCP and connected UDP sockets, available process names, approximate TCP receive/send rates, and enabled user services and enabled or running system services. Add **iNiR Scope Light** from desktop edit mode after installing it from the Hub. The desktop face works with Material; other locations are not included.

The widget runs `python3`, `ss` (iproute2) and `systemctl` locally. It requests the Hub's `process` permission to run these commands. It does not request elevated privileges, make network requests, or change connections, services or startup settings. It refreshes every five seconds by default while the widget is visible and active.

Process names and TCP counters depend on kernel permissions and availability. Unknown owners do not imply malicious activity. TCP rates use differences in kernel counters between snapshots and can be unavailable; UDP rates are not provided. The User tab lists enabled systemd user services but does not list desktop session startup applications. The System tab lists enabled or running services. Runtime state is only reported for services shown as running; unit file paths are not queried. These views require a working systemd user or system bus.

The separate [full edition](https://github.com/alexandermarquesm/inir-scope) offers administrative actions and has different permission requirements.

Use search, filters, grouping and pagination to explore entries. Widget settings control refresh interval (2–60 seconds, default 5) and rows per page (3–12, default 6).

Use the eye icon to hide or reveal connection addresses; search text is masked while hidden. The setting resets when the widget reloads and does not hide process names or other potentially sensitive information.
