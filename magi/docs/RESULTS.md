# Verification results — 2026-10-06

Implementation and automated verification are complete within this environment.
**Live compositor, authentication and boot acceptance are not complete.** No
installed desktop, networking, audio, power, authentication or boot configuration
was changed during these checks.

| Check | Result | Evidence |
| --- | --- | --- |
| Python backend and installer tests | 27 tests pass | [backend-results.txt](backend-results.txt) |
| Isolated QML behavior assertions | 17 assertions pass | [behavior-results.txt](behavior-results.txt) |
| QML syntax | 39 files parse | [syntax-results.txt](syntax-results.txt) |
| Python compilation | Pass | `python3 -m compileall -q magi/scripts magi/shell/scripts magi/tests` |
| Screenshot matrix | 32 renders pass; logs have no QML errors | [render-results.txt](render-results.txt), [screenshots](screenshots/) |
| Live lock / idle / screencopy types | Components compile without instantiation | Screenshot logs |
| Desktop and greeter panel roots | Unverified; offscreen Qt has no PanelWindow backend | Screenshot logs explicitly say UNVERIFIED |
| User and system installer lifecycle | Pass with temporary XDG dirs and fake system roots | Backend tests; no services enabled |
| Hyprland / PAM / greetd / hardware integration | Required, not run | [ACCEPTANCE.md](ACCEPTANCE.md) |
| Mixed-scale monitors, hotplug while locked | Required, not run | Acceptance procedure |
| Plymouth progress, encrypted disk prompts, initramfs | Required, not run | Acceptance procedure |

The environment has Quickshell 0.3.1 and Hyprland 0.56.2 installed. It cannot reach
a live compositor for this task. Syntax-only lint is not a claim that layer-shell
geometry, seat access, keyboard capture or authentication works in a real session.

Each render runs from an immutable copy of `shell/` with private XDG directories,
software offscreen rendering, and a private D-Bus. Fixture mode prevents mutation
helpers, compositor queries, telemetry workers, authentication, notification
daemon, sleep guard and device trackers from starting. Safe `/usr/bin/false` and
`/usr/bin/true` processes test operation failure and queue advancement. Application
metadata may be read from system desktop-entry directories, but application
execution is blocked. Authentication screenshots render the actual shared
AuthForm with inert signals; they do not authenticate or create a secure lock.

The screenshot matrix includes initialization, desktop, launcher, overview,
settings, notifications, greeter and lock at 1280×720, 1920×1080, 2560×1600,
and 1280×720 with 150% text. All use reduced motion. Individual captures and
contact sheets were inspected for legible text, panel boundaries, small-screen
reflow, auth-form fit and scrollable telemetry. Full/disabled motion interactions
and real compositor scaling remain in live acceptance.

Selected captures:

- [Desktop](screenshots/desktop-1920x1080-1.png)
- [Command center](screenshots/overview-1920x1080-1.png)
- [Enlarged command center](screenshots/overview-1280x720-1.5.png)
- [Initialization](screenshots/initialization-1280x720-1.png)
- [Enlarged greeter](screenshots/greeter-1280x720-1.5.png)
- [Session lock form](screenshots/lock-1280x720-1.png)

User/root installers were tested twice, uninstalled and rolled back with temporary
files. Tests also cover dry-run purity, startup conflict detection, managed-file
edits, transaction failure restoration and original configuration restoration.
Actual service startup, greetd graphics permissions, Plymouth boot rendering and
initramfs regeneration were not executed.

No writes from this task targeted OVERWATCH. Other workspace files changed
concurrently during implementation, so a before/after workspace diff is not
identical. Those unrelated edits were preserved and not reverted. MAGI's only
mention of an OVERWATCH runtime name is its installer conflict detector; all
MAGI preference/state/service paths and IPC selectors are independent.
