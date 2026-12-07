# OVERWATCH feature verification

The daily-use implementation extends the existing Quickshell shell. Classic Combine is the new-install default atmosphere; existing preferences retain their choices. The installed desktop has not been replaced. This matrix distinguishes executable code, fixture verification, native rendering, and production acceptance; a rendered control does not prove a device operation succeeds.

Verification baseline: October 6, 2026, Quickshell 0.3.1, Hyprland 0.56.2, Qt 6.11.2. Native preview screens were eDP-2 at 2560×1600 and 1.6× scaling (1600×1000 logical), and HDMI-A-1 at 1920×1080 and 1× scaling. The preview uses temporary XDG preferences and private D-Bus, blocks external system operations, and excludes real idle and lock services.

## Features and evidence

| Phase | Capability | Verification evidence | Dependencies and limits |
| --- | --- | --- | --- |
| 1 | Versioned preferences, atomic saves, recovery, migration, reset, import/export | Python tests exercise restart, private permissions, corrupt current files, last-good recovery, failed replacement, invalid imports and duplicate JSON keys; QML harness verifies debounced save | Python 3; preference exports exclude credentials and clipboard contents |
| 1 | Semantic theme, density, 100–150% text, motion and fallbacks | Native Combine/stealth surfaces at both monitor scales, launcher typing/Tab/Escape at 100% and 150% text, and Tab/Escape across settings/control/dispatch/session/overview/calendar; QtTest exercises shared controls; QML fixtures exercise interrupted opening/closing, reduced and disabled motion | Optional extracted fonts/art; code backgrounds and letter icons work without them |
| 1 | Monitor routing and closing retention | Native panels explicitly opened on both named screens; QML fixture verifies an interrupted closing panel retains its original monitor | Permanent surfaces use screen Variants; physical hot-plug remains a production acceptance item |
| 1 | Installed window/focus refinements and bounded recovery | Stable ordering, hidden-address matching, closed-window removal and minimized focus tested; configuration-specific shell recovery replaces broad Quickshell process killing | `qs`, Hyprland; clipboard watchers remain shared session resources |
| 2 | Application/settings/action search, favorites, recents, desktop actions | QML ranking, explicit command review and calculator result exercised; launcher rendered natively | Desktop entry launch/actions and application startup remain production acceptance items; recents track shell launches only |
| 2 | Arithmetic and filename search | Precedence, negative exponents, arithmetic bounds, nesting and code rejection tested; literal `find` fallback and 60-result bound exercised on temporary files; cancelled/obsolete search cannot overwrite newer QML results | File search is opt-in; absolute selected folders, 3-second search budget, `fd`/`fdfind` or `find`; no content indexing |
| 2 | Clipboard preview, copy, pin/restart, delete, confirmed clearing | Worker fixtures preserve exact copied bytes and Unicode text, reject oversized/invalid text, verify private pin permissions, restart contents and clear confirmation | `cliphist`, `wl-copy`; at most 20 pins, 256 KiB per preview/pin; text, PNG and JPEG previews; real clipboard round trip remains production acceptance |
| 2 | Independent emoji fallback | Bundled data loaded and searched by the QML harness | Curated Unicode characters and provenance bundled; this is a fallback subset, not the entire Unicode emoji catalog |
| 2 | Searchable settings application | Native settings rendering at 150% text; appearance/audio/network/display navigation and reset/import workers exercised | Thirteen pages connect to services; native handoffs for advanced configuration; system-operation pages require their dependencies |
| 3 | Grouped taskbar, pins, active/minimized/attention indicators, previews and context menus | Grouping and monitor filtering tested; populated preview/menu/overview load with long-title fixtures and capture fallbacks | Hyprland and optional screencopy; top/bottom, 32–72 px size, auto-hide and all/current/primary policy; primary means first connected screen |
| 3 | Minimize, restore, maximize, half/quarter/center snapping and workspace movement | Mock compositor verifies argument rejection, previous focus, restore metadata, maximize toggle, mixed scale/reserved areas, rotation and geometry after monitor removal | `hyprctl`; real focus, drag/drop and live capture need production acceptance; restore brings minimized windows to the current workspace |
| 3 | Explicit window mode choice | Only the generated OVERWATCH Lua snippet is changed; new-window choice is observed before preference update | Existing windows change only through an explicit conversion action; default preserves the configured compositor mode |
| 4 | Observed operations with failure, cancellation and retry | Command arrays replace detached window/device mutations; unavailable service failures render in safe preview | External operation timeout is 30 seconds; intentional `>` command execution uses a reviewed shell command |
| 4 | NetworkManager common Wi-Fi workflows | Escaped SSID parsing, argument preservation, private temporary password handling, failure cleanup, UUID-scoped cancellation and enterprise rejection tested | `nmcli`, NetworkManager; enterprise and legacy WEP configuration hand off to native tools; passwords are not saved in OVERWATCH preferences |
| 4 | Bluetooth discovery, pairing, connection, removal and battery | Installed API metadata verified; missing-adapter rendering and operation timeout paths implemented | BlueZ and Quickshell Bluetooth; PIN/confirmation pairing requires a system Bluetooth agent; real device operations remain production acceptance |
| 4 | Audio devices, microphone, application volume and MPRIS | Installed PipeWire/MPRIS API metadata verified; unavailable-state rendering exercised | PipeWire, WirePlumber, participating MPRIS apps; live device removal and application routing remain production acceptance |
| 4 | Brightness, profiles, battery and idle settings | Actual sysfs/profile discovery replaces fixed capability lists; unavailable labels and disabled controls exercised | `brightnessctl`, power-profiles-daemon, UPower; hardware-specific operations remain production acceptance |
| 4 | Recording ownership, stop and output | Path/monitor/overwrite validation tested; an owned recorder fixture receives SIGINT and finalizes output successfully | `wf-recorder` and compositor capture; real video encoding/capture remains production acceptance |
| 4 | Display confirmation and independent rollback | Mock compositor verifies supported-mode rejection, confirmation, expired watchdog rollback, and refusal to overwrite unrelated snippets | Hyprland Lua API; watchdog serializes confirmation/revert through a file lock; physical mode changes remain production acceptance |
| 5 | Grouped dispatch history, expansion, actions, preferences and DND schedule | Private bounded snapshots survive worker restart; serialized action objects rejected; grouped historical entries load with no expired actions; replacement notification timers cancel and expire once | Actual server actions and scheduled delivery need production acceptance; contents/popups suppressed while locked; critical DND bypass defaults on |
| 5 | Month calendar and optional world clocks | Calendar renders natively; 42-day grid and December-to-January navigation exercised | Python zoneinfo for up to eight world clocks; no calendar-account synchronization |
| 5 | Atmosphere, event volume, voice and resource policy | Classic defaults, decorative-only decoding and immediate functional text verified; explicit effect choices with battery/motion/Stealth policy; rate-limited voice and event volume implemented | Optional extracted sounds and `pw-play`/`ffplay`/`cava`; soundtrack playback remains production acceptance |
| 5 | Honest telemetry | Unavailable GPU/network/battery/audio represented explicitly; measurements carry timestamps and stale state | Existing measurement scripts and system tools; no synthetic workload or fabricated GPU model |
| 5 | Immediate session lock and authenticated release | Isolated QML fixtures verify immediate acquisition request, trial upgrade, refusal to downgrade/release production lock, secret clearing on failure, and suspend waiting for secure acquisition | Real compositor WlSessionLock and PAM authentication are not replaced by these fixtures; production lock/hot-plug/focus acceptance remains required |
| 6 | Safe harness, syntax checks, lint and documentation | `tests/validate.py`, `tests/keyboard.py`, `tests/lint.py`, native preview and `git diff --check` | Harness cannot exercise real networking, power, session or lock mutations; native preview is temporary |

## Phase acceptance gates

All six phases have implementation coverage. Production release gates remain separate from fixture checks. No claim of desktop feature parity or full production acceptance is made.

| Phase | Demonstrated | Remaining production gate |
| --- | --- | --- |
| 1 | Persistence/recovery, shared keyboard primitives, interrupted transitions, missing assets, native mixed-scale rendering | Installed-desktop focus return and physical screen hot-plug; native preview keyboard typing/Tab/Escape passed on both monitors |
| 2 | Ranking, bounded arithmetic, private pin restart/copy fixtures, settings navigation, JSON management and emoji data | Real search-to-launch, desktop actions, clipboard/emoji compositor copying and sustained search stress |
| 3 | Grouping, menu/preview fallbacks, validated window commands and geometry fixtures | Real minimize/restore/maximize/snap, workspace drag/movement, attention and monitor removal |
| 4 | Failed-operation UI, argument/credential handling, watchdog rollback and recorder-stop fixtures | Real Wi-Fi/Bluetooth/PipeWire/brightness/profile operations, display trial and recorded video |
| 5 | Bounded snapshot history, expired action exclusion, calendar, defaults and lock state machine | Notification server action round trip, DND timing, audio playback and secure compositor/PAM locking |
| 6 | Automated checks and mixed-scale preview | Production acceptance above, physical disconnected-service recovery and wider hardware matrix |

## Validation commands

```sh
python3 tests/validate.py
python3 tests/lint.py
python3 tests/preview.py --check
git diff --check
```

The safe validator runs 47 Python tests, five keyboard workflows (seven QtTest passes including setup/cleanup), shell syntax and Lua parsing, Python parsing, and the integrated offscreen QML harness. It fails on runtime reference/type errors and binding loops. The real lock and idle components are replaced or excluded; compositor dispatches and device commands are blocked. Keyboard tests use the production interaction components with a fixed theme fixture.

`qmllint` has virtual `qs.core` and `qs.services` modules supplied by the harness. Remaining static warnings concern Quickshell's uncreatable `PanelWindow` metadata, layer-shell margins, and the Bluetooth adapter type metadata. These are separate from actionable runtime failures; they are not evidence that production locking or device operations were tested.

Native preview captures and its runtime log stay under `/tmp/overwatch-preview-evidence` with private permissions. The current native preview captures only its own isolated panel surfaces; it does not capture the surrounding desktop. Keep captures private. Optional game art is deliberately absent in preview. The installed shell continues running throughout.

Monitor overrides currently apply wallpaper selection; per-monitor text overrides are validated and retained in the schema but are not applied. Text scaling uses the global accessibility setting. Shortcut diagnostics report duplicate bindings, not every possible compositor or application conflict.

## Classic restoration verification — November 2, 2026

The restoration adds taskbar identity regression tests through real taskbar delegates and keyboard events, application-scoped pinning, a common effects policy, settings-target focus tests, schema-v2 migration, and transactional rollout/rollback tests. The validator exercises every settings catalog destination and can export isolated renders using `--render-dir`.

New native evidence uses the available Wayland display at 1707×1067 logical resolution, with 100% and 150% text. The preview captures its own QML panel surfaces; the current compositor does not support the old `grim` capture protocol. This verifies rendering and panel keyboard flows, not real Hyprland window operations or a two-monitor layout. Current compositor/PAM, physical device, hot-plug and live audio acceptance remain separate.

The Qt 6 test runner and linter are selected explicitly when installed under `/usr/lib/qt6/bin`, avoiding incompatible system wrappers. Static Quickshell metadata warnings remain recorded separately from runtime failures.
