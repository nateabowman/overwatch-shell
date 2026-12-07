# Classic restoration — November 2, 2026

Implemented and installed the Classic Combine restoration against the current working tree. Existing uncommitted work was retained. The rollout changed 33 installed shell/preference files and verified each resulting hash. A subsequent deployment dry-run reports no differences.

Classic is selected, OVERWATCH Stealth is off, sound mode is effects plus voice, and the five configurable effects are enabled. Wallpaper, backdrop mode, text scale, density, event volume, motion preferences, launcher favorites/recents, taskbar configuration, notification choices, idle settings and monitor overrides were preserved. The installed Wardogs routing bridge and live-routing marker remain intact. No shell was restarted or switched; Hyprland, boot/login integrations, MAGI and other shell projects were not changed.

## Delivered behavior

- Restored chamfered controls, Combine typography and labels, interaction sounds, decorative decoding, workspace/minimized taskbar tags, and compatible quiet/accessibility modes.
- Fixed application/window identity for ungrouped and grouped previews, context menus and application pinning. Menu and Shift+F10 work through actual taskbar delegates; an open preview/menu keeps auto-hide reachable.
- Unified requested/effective effects status across controls and consumers, including lock-screen scanlines. Functional status, notification summaries and authentication messages remain immediate.
- Added shared launcher/settings search for 26 destinations, navigation with scrolling and focus, searchable shortcut bindings with offline defaults/conflicts, and an effects status dashboard with bounded previews.
- Added schema-v2 migration and a transactional deployment/rollback helper. General migration preserves old choices; the explicit Classic rollout selects the restored experience.
- Fixed Qt 6 tool selection, scrolling Shape clipping, and deferred calendar focus acquisition found during verification.

## Verification

- 47 Python tests, including migration and deployment rollback/failure cases: pass.
- Seven QtTest keyboard results: pass.
- 109 integrated QML checks, including every settings target and seven offscreen renders: pass.
- Qt 6 lint and `git diff --check`: pass. Quickshell static metadata warnings remain in the lint log.
- Native isolated panel preview on one 1707×1067 logical Wayland display: pass. Launcher typing, calculator search, Tab and Escape work at 100% and 150% text size; settings/control/notifications/session/overview/calendar navigation passes.
- Native captures contain only the preview's own QML surfaces. The available compositor does not support the previous `grim` capture protocol.

Real Hyprland window focus/minimize/restore/maximize/snap, multiple physical monitors/hot-plug, live audio/device operations, and PAM/compositor locking remain production acceptance items. The isolated command firewall blocks real system operations during tests; these results do not certify them.

## Evidence and rollback

Initial source snapshot:
`$HOME/.local/state/overwatch/backups/classic-20261103T015421Z/source-before.tar.gz`

Installed-file rollback snapshot and verification evidence:
`$HOME/.local/state/overwatch/backups/classic-rollout-20261103T021243955409Z/`

The snapshot contains `manifest.json`, original bytes for every changed file, `verification/verification.json`, test logs and private native/offscreen panel captures.

```sh
python3 tools/deploy_classic.py --rollback $HOME/.local/state/overwatch/backups/classic-rollout-20261103T021243955409Z
```

Rollback restores matching deployed files and preserves any later edits for reconciliation.

Named workspaces, saved app-launch groups, a replayable startup sequence and richer radio controls remain subsequent feature candidates, outside this release.

## Laptop login profile synchronization — November 2, 2026

Follow-up inspection of `/usr/local/libexec/overwatch-session` established that the actual OVERWATCH login uses `~/.config/overwatch-tty2`. The first rollout above updated only the standard configuration root. Both roots are now synchronized with the latest project shell and owned Hyprland snippets: 125 shell files verified per profile, with only the intentional routing/startup adaptations in `owctl` differing from the source.

The dedicated profile retains its private-bus authentication agent and cursor setup. Its own favorites/recents and other user settings were preserved while selecting Classic. The Wardogs redirect marker was backed up and removed at the user's request to use Overwatch after restart. Startup was verified through mocked command execution in both profiles; no live shell or system restart was performed.

Repeatable synchronization:

```sh
python3 tools/deploy_classic.py --apply --config-home $HOME/.config --config-home $HOME/.config/overwatch-tty2 --sync-hypr --select-overwatch
```

Rollback snapshot and startup verification:
`$HOME/.local/state/overwatch/backups/classic-rollout-20261103T025351963380Z/`

Final dry-run reported zero changes. Installed Lua/shell syntax checks and all six deployment tests passed, including dedicated-profile preservation and reversible route selection.
