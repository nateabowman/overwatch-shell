# MAGI — NERV Operations Desktop

Independent Quickshell 0.3.1 shell for Hyprland 0.56+. The compact station bar and
left rail keep workspace IDs and compositor layouts intact. The command center
combines live window captures with MELCHIOR compute, BALTHASAR link observations,
and CASPER session readings. Orange marks controls; red marks critical messages
and actual operation failures. All artwork and tones are original.

**Implementation is ready for disposable-session acceptance, not yet certified
for daily authentication or power use.** See [acceptance](docs/ACCEPTANCE.md),
[results](docs/RESULTS.md), and [screenshots](docs/screenshots/). Offscreen captures
are clearly labeled fixtures, including the shared authentication form. They do
not demonstrate a secure lock, a working login, or a live window capture.

## Dependencies

Required: Linux `/proc` and `/sys`, Python 3, Quickshell 0.3.1 with QtQuick Controls,
QtMultimedia, Wayland, Hyprland, PAM and service modules, Hyprland 0.56+, `ip`.
Qt6 SVG support is needed for wallpaper. Fonts and their SIL OFL licenses are
bundled; system Sans Serif and Monospace are fallbacks.

Device integrations are optional: PipeWire, BlueZ and `bluetoothctl`,
NetworkManager (`nmcli`, `nm-connection-editor`), `brightnessctl`, UPower, MPRIS,
and `blueman-manager`. GPU discovery uses NVIDIA `nvidia-smi` or Linux DRM sysfs.
Missing readings show Unavailable with errors in Diagnostics. Shell tones default
to muted. No dependency installation or networking changes happen automatically.

For logind external-sleep and session-lock integration, install `python-dbus` and
`python-gobject` (package names vary). CASPER shows sleep-guard readiness. The
helper holds a logind delay inhibitor while requesting a lock. External suspend
is subject to logind's delay limit; failures remain visible. MAGI's own Suspend
button and idle suspend wait for confirmed secure lock and cancel on timeout.

Tests need `dbus-run-session`, Python unittest, Quickshell, and Pillow for optional
contact sheets. No desktop D-Bus address, compositor signature or display is
passed into fixtures.

## Try and install

From the repository root, within a disposable Hyprland session:

```sh
magi/scripts/magictl start
magi/scripts/magictl overview
magi/scripts/magictl stop
```

Inspect and install for your user:

```sh
magi/install.sh --dry-run
magi/install.sh
# Explicit opt-in: add startup and three bindings to hyprland.lua
magi/install.sh --dry-run --wire
magi/install.sh --wire
```

User files install beneath `$XDG_DATA_HOME/magi` (default `~/.local/share/magi`).
`~/.local/bin/magictl` is a small launcher; add that directory to PATH. `--bin-dir`
can choose another directory. Preferences live in `$XDG_CONFIG_HOME/magi`;
installation manifests and timestamped backups in `$XDG_STATE_HOME/magi`.
Quickshell manages its IPC socket under the current user's XDG runtime directory
and selects MAGI by the exact configuration path. No OVERWATCH paths are used.

Optional wiring writes `~/.config/hypr/magi.lua` and adds one `dofile` line to
`hyprland.lua`. It detects common shell names and conflicting bindings, refusing
wiring without modifying files. The scan is conservative and cannot resolve all
Lua indirection; review your configuration yourself. Install without `--wire` to
coexist while you decide which shell owns the bar and notification D-Bus name.
Never run two notification servers as your normal desktop. No window rules,
workspace assignments, animations, borders, or application layouts are installed.

Generated bindings: Super+Space Launcher, Super+Tab Command Center, Super+L Lock.
In command center: arrows select windows, Enter focuses, 1–9 previews a station,
Alt+1–9 moves the selected window; cards can be dragged onto any listed station.
Existing stations outside 1–9 are selectable by their buttons. Escape closes all
command-center surfaces. In launcher: type to filter, Up/Down select, Enter
launches, Tab reaches favorites and other controls.

## Configuration and everyday controls

Settings persist text scaling 100–150%, compact/wide rail, full/reduced/disabled
motion, original tone volume, initialization, selected overview monitors,
favorites, station labels, idle timeouts, notification policy and quiet work.
Compositor scaling stays under your existing Hyprland configuration. At narrow
logical widths, telemetry moves beneath previews into a scrollable group.

Expansive mode uses the invoking monitor for window controls and selected
secondary monitors for previews and telemetry. It operates only while the
command center is open. Missing invoking screens route controls to the first
remaining screen. Screens use logical dimensions supplied by Quickshell.
Visible cards capture live through ScreencopyView; hidden, offscreen and locked
cards release their source. Capture failures retain window identity and an
explicit Preview unavailable label. Application launch uses DesktopEntries.

Settings includes output/microphone selection and volume/mute, brightness,
network and Bluetooth configuration tools, battery status, media transport,
and idle inhibition. Tray items activate with a click; press and hold opens the
context menu where supported. MAGI's inhibitor is attached to a visible desktop
panel and also disables its own idle sequence.

Notification history stores bounded in-memory summaries, retaining expired
notifications without stale actions. Nothing is persisted to disk. Quiet work
mutes only shell tones and defers popups to history. Application audio is
untouched; critical popup bypass is a separate option, off by default. Locked
sessions suppress all popups and history surfaces. Panel transitions obey motion
preferences; this release has no continuous decorative animation.

Resource telemetry samples every two seconds. GPU, connection metadata,
Bluetooth and inhibitor discovery run at startup and on demand. Each reading
includes availability, observation time, value and error. After six seconds a
retained reading is marked stale. Link UP is not an internet-connectivity check.
Initialization shows actual discoveries and yields to the desktop by four seconds
without waiting for optional services. Skip, disable and replay are provided.

## IPC

```sh
magictl start                 # idempotent start
magictl launcher
magictl overview
magictl settings
magictl notifications
magictl quiet on              # on / off / toggle required
magictl lock
magictl session
magictl diagnostics
magictl status
magictl stop                  # refuses while locked
```

Unknown arguments fail with a nonzero exit. The shell returns errors for rejected
IPC. Serialized desktop operations show failures in open surfaces and a desktop
banner. Diagnostics contains service errors and observation times. Device manager
applications are optional; a missing executable produces a visible failure.

## Greeter and session lock

The greeter is a separate configuration/process under `shell/auth/greeter.qml`.
It uses Greetd for username, arbitrary successive prompts, visible/hidden
responses, errors, cancellation and Hyprland launch. It never imports desktop
telemetry, notification, preference, audio, or window services.

The desktop lock uses WlSessionLock surfaces on every screen and the system PAM
`login` service. Authentication begins on request and answers each PAM prompt
separately. Responses are cleared locally and across surfaces on submission,
prompt changes, cancellation, and completion. Only PAM success unlocks. There
is no trial unlock, timeout unlock, or IPC unlock. A lock request and the
compositor's secure confirmation are shown as separate states.

Install greetd prerequisites and a `greeter` system account using your distro's
instructions, retaining a working recovery VT. Then inspect/install explicitly:

```sh
sudo magi/auth/install-system.sh --dry-run
sudo magi/auth/install-system.sh
# Review /etc/greetd/config.toml, then enable greetd manually after VM acceptance.
sudo magi/auth/rollback.sh --dry-run
sudo magi/auth/rollback.sh
```

The installer backs up greetd configuration and installs a minimal Lua greeter
compositor config. It does not enable/restart services or disable other display
managers. Greetd launches the user's ordinary Hyprland configuration; user-side
MAGI startup must be installed separately if desired. Test graphics/seat access
for the greeter account in the VM before enabling it.

If PAM fails, cancel and retry; a backend failure remains locked. If the lock
process dies, conformant compositors retain the lock. Switch to another VT
(Ctrl+Alt+F3), authenticate there, and end/restart the affected graphical session.
Do not kill a locked shell expecting it to unlock. Keep recovery access while
validating multi-monitor hotplug and suspend. The installer does not rewrite PAM.

## Optional Plymouth

```sh
sudo magi/plymouth/install-system.sh --dry-run
sudo magi/plymouth/install-system.sh
sudo magi/plymouth/rollback.sh
```

Plymouth artwork consumes actual boot-progress callbacks and boot messages,
with separate password/question prompts. It does not simulate discoveries or
login. Install and rollback update the theme/config only; rebuild the initramfs
with your distribution tool after reviewing the changes. Automatic boot-image
rebuilding is intentionally not performed. Validate disk-unlock prompts and boot
recovery in a VM before daily use.

## Reversible removal

Stop an unlocked shell, then run `magi/uninstall.sh --dry-run` followed by
`magi/uninstall.sh`. The installed copy also has these scripts. Files whose hashes
still match the manifest are removed or restored from timestamped backups;
later edits are preserved with the backup location printed for manual merging.
The manifest retains unresolved entries. Preferences/history policy are retained;
remove `$XDG_CONFIG_HOME/magi` yourself only if you want to discard preferences.
Empty directories and backups remain for recovery. Root integrations have their
own manifests and rollback scripts and must be removed separately.

Do not delete the manifest or backup directory before rollback. A failed install
restores completed file writes. A second install preserves the first pre-install
backup. An edited managed file stops upgrades before any file writes.

## Development and references

```sh
python3 -m unittest discover -s magi/tests -v
python3 magi/tests/behavior.py
python3 magi/tests/render.py --all
```

See [architecture](docs/ARCHITECTURE.md) and [acceptance procedure](docs/ACCEPTANCE.md).
Patterns adapted from OVERWATCH are attributed in [NOTICE](NOTICE.md) and MIT
[LICENSE](LICENSE). Font licenses and provenance are in `shell/assets/fonts`.

The implementation follows the official [Hyprland Lua dispatchers](https://wiki.hypr.land/configuring/core/dispatchers/),
[Quickshell ScreencopyView](https://quickshell.org/docs/v0.3.0/types/Quickshell.Wayland/ScreencopyView/),
[Greetd](https://quickshell.org/docs/v0.3.0/types/Quickshell.Services.Greetd/Greetd/),
[PAM](https://quickshell.org/docs/v0.3.0/types/Quickshell.Services.Pam/PamContext/),
[session lock](https://quickshell.org/docs/v0.3.0/types/Quickshell.Wayland/WlSessionLock/),
and [idle inhibitor](https://quickshell.org/docs/v0.3.0/types/Quickshell.Wayland/IdleInhibitor/) APIs.
