#!/usr/bin/env python3
"""Add unique OVERWATCH panel shortcuts to Nate's existing Hyprland binds."""
from pathlib import Path
import os
import shutil
import tempfile

target = Path.home() / ".config/hypr/config/binds.lua"
marker = "-- OVERWATCH daily-use panel shortcuts (managed by OVERWATCH)"
anchor = "-------------------------------\n---- WORKSPACES & MONITORS ----\n-------------------------------"
block = '''-- OVERWATCH daily-use panel shortcuts (managed by OVERWATCH)
hl.bind(mainMod .. " + G",           hl.dsp.exec_cmd(shellCall .. "overview"))
hl.bind(mainMod .. " + Comma",       hl.dsp.exec_cmd(shellCall .. "calendar"))
hl.bind(mainMod .. " + SHIFT + R",   hl.dsp.exec_cmd(shellCall .. "recording start"))
hl.bind(mainMod .. " + CONTROL + SHIFT + R", hl.dsp.exec_cmd(shellCall .. "recording stop"))
hl.bind(mainMod .. " + SHIFT + D",   hl.dsp.exec_cmd(shellCall .. "diagnostics"))

'''

text = target.read_text()
if marker in text:
    print("OVERWATCH panel shortcuts are already installed")
    raise SystemExit(0)
if anchor not in text:
    raise SystemExit(f"Expected insertion point not found in {target}; left it unchanged")
backup = target.with_name(target.name + ".pre-overwatch-shortcuts")
if not backup.exists():
    shutil.copy2(target, backup)
updated = text.replace(anchor, block + anchor, 1)
fd, temporary = tempfile.mkstemp(prefix=".binds-", dir=target.parent)
try:
    with os.fdopen(fd, "w") as stream:
        stream.write(updated)
        stream.flush()
        os.fsync(stream.fileno())
    os.chmod(temporary, target.stat().st_mode)
    os.replace(temporary, target)
except BaseException:
    try:
        os.unlink(temporary)
    except FileNotFoundError:
        pass
    raise
print(f"Added unique OVERWATCH shortcuts to {target}")
