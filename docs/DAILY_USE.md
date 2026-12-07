# OVERWATCH daily use and configuration

Classic Combine is the new-install default: angular controls, decorative terminal text, dispatch voice, static transitions, scanlines and waveform. Operational keeps restrained effects and event sounds; Minimal disables sounds; Cinematic remains available. Presets establish effect choices; explicit controls override them. Continuous effects pause on battery, decorative animation respects reduced/disabled motion, and sound cycling consistently selects silent, effects, or effects plus voice. Stealth preserves the neutral work appearance. The shell runs without extracted game assets and uses system fonts, architectural backgrounds and letter icons when assets are unavailable.

## Start and update

Quickshell 0.3.1 and Hyprland 0.56.2 with Lua configuration are the verification baseline. Python 3 is required for settings and operation workers. Use the existing installer when ready to update the installed copy:

```sh
./install.sh --no-assets
qs -c overwatch kill
qs -c overwatch -d
```

The installer backs up the installed shell to `overwatch.pre-overwatch` if a backup does not already exist. `--wire` adds the OVERWATCH require line to the Hyprland Lua configuration and enables the repository's floating-window configuration. Leave `--wire` off to preserve existing compositor wiring. Boot/login theming remains optional and separate.

Installation does not erase preferences or private clipboard pins. Before replacing an older installed shell, compare any local refinements with this repository. The window ordering, focus and titlebar refinements found during this update have been reconciled into the source; unrelated local customizations still belong to the user.

## Open workflows

Search for Settings, Workspace overview, Calendar or Diagnostics in the launcher, or use the compatible helper:

```sh
~/.config/quickshell/overwatch/scripts/owctl settings
~/.config/quickshell/overwatch/scripts/owctl overview
~/.config/quickshell/overwatch/scripts/owctl calendar
~/.config/quickshell/overwatch/scripts/owctl diagnostics
~/.config/quickshell/overwatch/scripts/owctl recording start
~/.config/quickshell/overwatch/scripts/owctl recording stop
```

Direct IPC remains available through `qs -c overwatch ipc call shell toggle settings`. Panels open on their originating monitor and release keyboard capture on dismissal. Escape closes interactive panels. Tab moves through controls; Enter/Space activates buttons and toggles; arrows/Home/End operate sliders. Settings sidebar and content scroll focused buttons into view.

Launcher queries search application names, generic names and categories, along with shell actions. Right-click or Shift+F10 opens favorites and desktop actions. Recents include applications launched through this shell. `=2*(3+4)` computes and offers a copy action. `>printf hello` opens an explicit execution review. Ordinary search text never becomes a command.

Reviewed commands run with a 30-second limit; their result appears in Settings. Use a terminal for longer jobs. Advanced native applications and the screenshot editor launch independently of this limit. Calculator and emoji copying wait for `wl-copy` to succeed; failures keep the launcher open with a retry path.

Enable filename search in Settings → Launcher and add absolute folders individually. Results are capped at 60 files within a 3-second budget; stale jobs are cancelled. This feature does not index file contents.

Clipboard history supports text and PNG/JPEG previews, individual deletion, pins and confirmed clearing. Pins contain actual clipboard contents and remain on this account across restarts. Clearing history retains pins; delete a pin to remove its saved contents. Limits are 20 pins and 256 KiB per preview/pin. Emoji data is bundled independently of Noctalia.

Each window has its own taskbar button by default. Left-click switches or restores, middle-click closes, and right-click maximizes. Press Menu or Shift+F10 for window actions and pinning. Settings → Panels can group buttons by application and controls placement, size, auto-hide and monitor policy. Hover opens previews; unavailable captures show icons/titles. Overview supports workspace selection with 1–9, window selection with arrows, Enter to focus, Alt+1–9 to move, and dragging a card onto a workspace.

## Discovery and effects

Search the launcher or Settings for **voice**, **scanlines**, **text size**, **taskbar grouping**, or **keyboard shortcuts**. A settings result opens the page, scrolls to the control, and focuses it without changing its value. Settings uses the same catalog as launcher search.

Appearance includes an effects dashboard for event sounds, voice, decoding, scanlines, static, waveform and ambient audio. It distinguishes the saved choice from effective capability and explains Stealth, motion, battery, missing assets and missing tools. Visual previews end after two seconds; sound previews obey the same policy and rate limits as normal playback. An active waveform still needs playing audio; ambient lock sound needs the lock to be active.

Shortcuts is searchable by action, category and keys. It reads live Hyprland bindings, marks unbound actions and reports conflicting keys. If Hyprland is unavailable it explicitly labels documented defaults. The guide does not rewrite your keybindings or install a new global shortcut.

Taskbar hover previews and action menus preserve the selected window in ungrouped mode, including when two windows belong to the same application. Grouped mode shows the matching application windows. Menu and Shift+F10 open actions; ungrouped right-click still maximizes. Workspace and HELD/minimized labels are restored. An open preview/menu holds an auto-hidden taskbar open.

The existing IPC surface is preserved. `qs -c overwatch ipc call shell setting voice` opens a specific setting; `state` and `diagnostics` include effective effects status.

## Preference storage and recovery

| Data | Default location | Behavior |
| --- | --- | --- |
| Preferences | `~/.config/overwatch/preferences.json` | Versioned, validated, debounced atomic writes; private file |
| Last-good preferences | `~/.config/overwatch/preferences.last-good.json` | Recovery after unreadable or invalid current preferences |
| Legacy migration source | `~/.local/state/overwatch/state.json` | Existing appearance and sound choices imported on first load |
| Notification snapshots | `~/.local/state/overwatch/notification-history.json` | Bounded private history, no serialized action objects |
| Clipboard pins | `~/.local/share/overwatch/clipboard-pins.json` | Private separate contents, excluded from preference exports |
| Display/window choices | `~/.local/state/overwatch/display-settings.json` | Owned snippet settings |
| Hyprland choices | `~/.config/hypr/overwatch/preferences.lua` | Only this generated snippet is managed by settings operations |
| Window restore metadata | `$XDG_RUNTIME_DIR/overwatch/windows.json` | Temporary geometry/minimize metadata |

XDG configuration, state and data overrides are honored for these stores. Extracted assets retain the existing discovery paths and compatibility aliases. Preferences → Diagnostics provides validated JSON import/export, section resets and save retries. Export to a separate absolute filename. Import replaces preference sections and rejects unknown fields, unsupported versions, invalid types/ranges and credential fields. Clipboard pins and notification history are separate stores and are not exported with preferences.

Preferences now use schema version 2. Version-1 files import with their previous appearance, sound and personal data intact; missing effect choices are derived from the old atmosphere. Legacy `state.json` keeps its existing appearance/sound choices and gains Classic presentation. The new persistent `effects` section contains `decode`, `scanlines`, `static`, `waveform` and `ambient` booleans.

An invalid current preferences file is retained while last-good values are loaded; the next successful save replaces it. A failed write keeps the previous file and reports a retryable error. Preserve the invalid file for inspection before manually resetting it. A corrupt clipboard/history store reports failure; back it up before moving it aside and retrying its worker. Shell recovery targets the OVERWATCH configuration rather than killing every Quickshell process.

For a monitor-specific wallpaper, import a validated preferences file containing a `monitors` object such as `{"eDP-2":{"wallpaper":1}}`. Wallpaper numbers refer to the discovered wallpaper order. Text size currently applies globally through Motion and accessibility; per-monitor text values in the schema are reserved.

## System services and advanced configuration

| Workflow | Dependency | Advanced handoff |
| --- | --- | --- |
| Audio and application volume | PipeWire/WirePlumber, Quickshell PipeWire | `pavucontrol` |
| Wi-Fi scanning/authentication/saved connections | NetworkManager, `nmcli` | `nmtui` or a native NetworkManager editor for enterprise/WEP |
| Bluetooth devices | BlueZ, Quickshell Bluetooth, pairing agent when required | `blueman-manager` |
| Brightness | Supported sysfs backlight and `brightnessctl` | Native display/hardware tools for unsupported devices |
| Power profiles and battery | power-profiles-daemon, UPower | Only reported profiles are enabled |
| Media | MPRIS applications | Artwork/seeking shown only when supported |
| Clipboard | `cliphist`, `wl-copy`, `wl-paste` watchers | Private shell pins are separate from cliphist history |
| Recording | `wf-recorder`, compositor capture | Current monitor, MP4 output in `~/Videos/OVERWATCH` by default |
| Display changes and shortcuts | Hyprland Lua APIs and `hyprctl` | Existing user configuration remains outside the owned snippet |
| Game sounds and radio | Extracted assets, `pw-play`, `ffplay` | Optional; event volume is independent of system volume |

Settings displays pending work and failures with cancellation/retry where supported. Wi-Fi passwords arrive over stdin, are supplied through a private temporary file, and are removed after completion/failure. They are never written into shell preferences. Personal authenticated profiles use NetworkManager's not-saved secret flag; reconnecting may require authentication again. Enterprise and WEP configuration use native tools.

Display trials last 15 seconds. Confirm persists the chosen mode/scale in the owned snippet; Revert or timeout restores the previous mode. An independent watchdog continues if the shell exits, and confirmation/revert are serialized. The worker refuses to overwrite an unrecognized snippet. New-window mode rules affect new windows; converting existing windows requires a separate explicit action.

Recording runs as an owned process. A visible bar indicator stops it with SIGINT to finalize output. Existing output filenames are refused. Stop recording before restarting the shell; crash/restart finalization is not part of the demonstrated recorder fixture.

## Notifications and session security

Notifications group by application and expose expansion, actions, dismissal and per-application popup/history/sound choices. Historical entries retain readable snapshots but never keep expired action objects. Quiet hours support overnight schedules. Critical notifications bypass DND by default; this can be disabled. Locked sessions hide notification contents and suppress popup/sound delivery.

Idle timeouts must follow dim ≤ lock ≤ screen off ≤ suspend. Idle inhibitors and Stay awake are respected; automatic suspend is limited to battery operation. Suspend requests a production lock and waits for the compositor's secure signal. A failed lock acquisition cancels suspend.

The session lock is requested immediately, before decorative animation. Only successful authentication releases a production lock. Trial locking is explicit (`owctl lock-test`) and self-releasing; a production request upgrades a trial and removes its timer. A trial request cannot downgrade an existing production lock. See the [Quickshell session-lock semantics](https://quickshell.org/docs/v0.2.1/types/Quickshell.Wayland/WlSessionLock/).

Production PAM, compositor locking, physical monitor removal and real device operations still need the acceptance checks listed in [FEATURE_MATRIX.md](FEATURE_MATRIX.md). The safe fixture harness deliberately cannot perform these operations.

## Validate changes

```sh
python3 tests/validate.py
python3 tests/validate.py --render-dir /tmp/overwatch-classic-renders
python3 tests/lint.py
python3 tests/preview.py --check
```

The first command uses private settings/D-Bus, blocked commands and fake lock/PAM types. The preview briefly cycles updated panels on connected screens with temporary preferences and excludes real lock/idle services. It exits automatically and leaves the installed shell running. Local screenshot evidence remains private under `/tmp/overwatch-preview-evidence`; do not commit or publish it.

For installation troubleshooting, boot/login options, existing keybinds and asset extraction, see [TUTORIAL.md](../TUTORIAL.md). For the supported Lua dispatcher and monitor APIs, see the official [Hyprland dispatch documentation](https://wiki.hypr.land/configuring/core/dispatchers/) and [monitor documentation](https://wiki.hypr.land/configuring/core/monitors/).

## Classic rollout and rollback

`python3 tools/deploy_classic.py --dry-run` reviews the installed-file differences. `--apply` snapshots changed files and preferences, preserves the installed Wardogs routing bridge, installs OVERWATCH files, selects Classic, turns OVERWATCH Stealth off, and enables effects plus voice. It preserves wallpaper, text scale, sound volume, motion accessibility, favorites, history and monitor settings. It does not restart shells, switch active routing, or edit Hyprland/boot/login configuration.

The helper prints the rollback directory under the user's state directory. Use `python3 tools/deploy_classic.py --rollback /absolute/path/to/classic-rollout-snapshot` to restore it. Rollback reports and preserves later file edits instead of overwriting them. This helper explicitly selects Classic; ordinary preference loading/migration preserves existing choices.
