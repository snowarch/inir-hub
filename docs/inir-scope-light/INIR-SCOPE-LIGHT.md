# iNiR Scope Light

A read-only desktop view of established TCP and connected UDP connections, process names when available, approximate TCP traffic, and enabled user and enabled or running systemd services.

Install it from the Hub, then enter desktop edit mode and add **iNiR Scope Light**. Use the tabs to switch between connections, user services and system services. Use the search, filters, grouping and page controls to explore entries. Refresh interval and rows per page can be changed in widget settings.

The widget needs Python 3, `ss` from iproute2 and `systemctl`. It runs local commands without administrator privileges and requests the Hub's process permission. Data refreshes every five seconds by default while the widget is visible and active.

Other users' processes can be hidden. TCP traffic is estimated from counters and may be unavailable; UDP traffic is not measured. The User tab lists enabled systemd user services but not desktop session startup applications. The System tab lists enabled or running services. Runtime state is only reported for services shown as running; unit file paths are not queried. A working systemd bus is required for service lists. Unknown owners and traffic rates are not security verdicts.

The separate [full edition](https://github.com/alexandermarquesm/inir-scope) includes administrative controls and has different requirements.

Use the eye icon to hide or reveal connection addresses; search text is masked while hidden. The setting resets when the widget reloads and does not hide process names or other potentially sensitive information.
