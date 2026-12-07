# Acceptance checklist

Offscreen and temporary-file tests are prerequisites; the following live tests
remain required. Use a snapshot VM with a recovery VT, not the installed desktop.

## Automated, available here

- [x] Preference types/ranges, version, unknown fields, station labels and idle ordering.
- [x] Atomic replacement failure, private file mode, last-good recovery, malformed requests.
- [x] CPU/memory/network parsing, warmup, missing readings, device timeouts.
- [x] Argument injection rejection and fixture mutation blocking.
- [x] Install twice, dry run, wiring conflict, uninstall, rollback, edited-file preservation in temporary roots.
- [x] Stable window identities, closed-window reduction and workspace-ID preservation in QML.
- [x] Monitor routing/hotplug fallback, unavailable and stale display behavior in QML.
- [x] Quiet persistence, locked IPC restrictions and initialization deadline in QML.
- [x] Serialized operations continue after visible failures in QML.
- [x] Final 32-image screenshot matrix and visual inspection (see RESULTS).

## Disposable Hyprland 0.56+ session

1. Start using private XDG config/state/runtime directories, on a dedicated
   session bus. Ensure no other notification daemon runs. Confirm `hyprctl
   version -j` and `qs --version` match supported versions. Start MAGI from source.
2. Confirm no compositor configuration errors, duplicate bars, input-blocking
   transparent reservations, or log errors. Verify clickable bar/rail and exact
   reserved logical size on every monitor.
3. Launch a real app with keyboard search; favorite/unfavorite it, restart, and
   verify persistence. Switch to existing nonsequential workspace IDs and verify
   station labels never rename IDs or alter layout.
4. Open overview, play a video or animate a clock, and confirm every visible
   preview updates. Scroll cards offscreen and close/lock: inspect captures release.
   Test unavailable capture fallback, arrow/Enter focus, drag move, Alt+number move,
   floating toggle and close, with tiled and floating applications.
5. Enable expansive overview for specific screens. Invoke from each screen, remove
   the invoking monitor, and confirm controls transfer. Escape closes all surfaces.
   Verify only selected monitors are used; test rotated monitors and scale 1/1.5/2.
6. Run at 1280×720, 1920×1080 and 2560×1600 logical sizes, text 100/125/150%, all
   motion modes. Scroll telemetry and settings; verify keyboard focus rings and
   plain action labels remain usable.
7. Change output and microphone selections, volume/mute, brightness, network and
   Bluetooth tools; observe actual hardware state and failure feedback. Test
   battery, MPRIS transport and tray activation/menu where supported.
8. Send notifications with actions, ordinary and critical urgency. Check actions,
   dismissal, expiration, bounded history and clear history. Enable quiet: popups
   defer, app audio continues, critical bypass defaults off and responds to its
   own setting. Lock: no private content is visible on any monitor.
9. Test default-muted and adjustable original shell tones, motion policies and
   quiet behavior. Inspect real telemetry unavailable/stale paths and errors.
10. Start initialization with slow/broken optional services; confirm it ends within
    four seconds. Test skip, disable across restart, and replay.

## Authentication and power VM

- [ ] Install greetd with backup and review generated Lua config. Verify greeter
      account seat/graphics access and independent desktop-service lifecycle.
- [ ] Test correct/incorrect username/password, successive PAM challenges, echoed
      and secret prompts, backend errors, cancellation and Hyprland session launch.
- [ ] Test desktop PAM success/failure/cancellation and multiple prompts. Inspect
      fields cleared on every screen after each submission and prompt change.
- [ ] Plug/unplug screens while locked; new screens must be secured immediately.
- [ ] Kill the locked process: compositor must retain lock. Recover from another VT.
- [ ] Test MAGI suspend, idle suspend, external logind suspend/lid handling, session
      Lock signal, resume and secure-acknowledgement timeout. Verify delay-inhibitor
      behavior and an unavailable helper error. Do not assume external sleep can be
      cancelled when logind enforces its delay timeout.
- [ ] Verify idle configuration and respect for other applications' Wayland
      inhibitors. Toggle MAGI inhibition and inspect compositor behavior.

## System integration VM

- [ ] Snapshot, install root components twice, record manifests/backups, and rollback.
- [ ] Edit managed configs after install; rollback must preserve edits and print
      manual backup locations. Test partial-install failure and manual restoration.
- [ ] Test Plymouth actual progress/messages, question/password prompts, encrypted
      disk unlock, boot completion and fallback console. Rebuild initramfs explicitly
      after installation and restoration.
- [ ] Verify user uninstall restores only owned, unedited changes; preferences remain.
- [ ] Verify no OVERWATCH file or runtime path is modified by installers or shell.

The source work is confined to `magi/`. Other OVERWATCH files changed concurrently
outside this implementation; baseline diff equality therefore cannot certify the
whole workspace as unchanged. No attempt was made to revert those edits.
