# OVERWATCH

A Half-Life 2 Combine desktop for Linux: a full shell for Hyprland written in Quickshell,
plus a matching boot menu, boot splash, login screen and lock screen.

**Demo video:** <!-- paste the YouTube link here -->

It does not ship any Valve content. Art, sounds, fonts and the soundtrack are copied out of
**your own** Half-Life 2 install, on your machine, by a script.

## What you get

- **Top bar**: workspaces ("sectors"), focused window, tray, CPU / memory / GPU telemetry
  with hover cards, network, volume, battery, clock
- **Launcher** with favorites, recents, settings/actions, arithmetic and opt-in filename search,
  plus managed clipboard history and an independent emoji fallback
- **Classic Combine** restores angular controls, decorative decoding, dispatch voice, scanlines,
  and interaction sounds; quiet presets, Stealth, and reduced motion remain available
- **Settings** with direct control search, a searchable live shortcut guide, and an effects
  status dashboard explaining disabled, paused, and unavailable effects;
  validated persistent preferences with reset and JSON import/export
- **Workspace overview**, grouped taskbar menus, preview cards and discoverable snap layouts
- **Calendar**, optional world clocks, display confirmation/revert and recording controls
- **Floating windows** with title bars, snap to halves and quarters, minimize, maximize, a
  taskbar, and a window switcher that shows live previews
- **Control panel**: volume, brightness, Wi-Fi, Bluetooth, do not disturb, stay awake,
  power profile, and a radio that plays the game soundtrack
- **Notifications** grouped by application, with bounded persistent history, per-application
  preferences and scheduled do not disturb; critical DND bypass is configurable
- **Lock screen** (PAM), an idle "broadcast" screen before it locks, and a session menu
- **Game sounds** for nearly everything, with Overwatch dispatch voice lines (three levels:
  all, effects only, silent)
- **Stealth mode** (`SUPER+B`): the whole desktop turns into a plain, silent, ordinary-looking
  shell for work, and back
- **Boot menu, boot splash, login screen** in the same style (optional, needs root)

## Requirements

- Linux with **Hyprland 0.56 or newer using the Lua config** (`~/.config/hypr/hyprland.lua`)
- **Quickshell** 0.3 or newer
- Optional game assets: **Half-Life 2** installed through Steam (the 20th-anniversary build
  includes both episodes). Entropy Zero 2 optionally adds the Combine-alphabet font.
  The shell has code-native artwork and font/icon fallbacks when these are absent.
- **Python 3** for preferences and operation workers; individual system features need
  the dependencies listed in [daily-use configuration](docs/DAILY_USE.md).

Verified with fixture tests and isolated native previews on CachyOS (Arch), Hyprland
0.56.2 and Quickshell 0.3.1, using a 2560×1600 laptop panel at 1.6× and a 1920×1080
external monitor at 1×. See the [feature matrix](docs/FEATURE_MATRIX.md) for demonstrated
workflows and production acceptance limits. Classic Combine is the default atmosphere for new installations. Existing version-1 preferences migrate without replacing user choices.

## Install

    git clone https://github.com/nateabowman/overwatch-shell
    cd overwatch-shell
    ./install.sh --wire

Then log out and back in. Full walkthrough, package list, keybinds and troubleshooting:
**[TUTORIAL.md](TUTORIAL.md)**. Daily workflows, preference migration and safe validation:
**[docs/DAILY_USE.md](docs/DAILY_USE.md)**.

## Remove

    sudo ~/.config/quickshell/overwatch/boot/uninstall-system.sh   # only if you installed the boot/login pieces
    ./uninstall.sh

## Licence and credits

Code: MIT (see [LICENSE](LICENSE)). Half-Life, the Combine and all game content belong to
Valve; this is an unofficial fan project. The emblem is the Combine "claw", redrawn from the
in-game propaganda posters.
