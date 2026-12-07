# Architecture

`shell/shell.qml` owns per-monitor background, reservation, overview,
initialization and popup panels. Desktop panels render beneath application
windows; separate transparent input-free reservation panels reserve the bar and
rail. WlrLayershell overlay panels capture keyboard input only on the control
monitor while requested, releasing it immediately when closing. PanelLifecycle
retains content through motion-aware fades. A single Magi state closes all
surfaces and routes hotplug fallback.

`services/Preferences.qml` serializes a persistent Python JSON-line worker.
Candidates are validated against `shell/scripts/preferences.py`'s versioned
schema. The store uses private temporary files, fsync, atomic rename and a
validated last-good backup. Dirty edits made while a save is in flight survive
its response. Unknown fields and JSON duplicate keys are rejected. Recovery
retains corrupt originals until a later save. No legacy OVERWATCH import occurs.

`Telemetry.qml` owns serialized observation requests. A long-running read-only
worker retains CPU/network counters for deltas and bounded CPU history.
Individual readings follow this shared contract:

```typescript
type Reading<T> = {
  available: boolean;
  observedAt: number; // Unix seconds, including failed attempts
  value: T | null;
  error: string;
};
```

Compute has CPU {percent, history}, memory/storage byte counters and uptime
seconds. Connectivity has named interfaces, observed states, addresses, wireless
strength and byte/second deltas. Expensive discovery returns GPUs, connection
metadata, Bluetooth and logind inhibitors. Session contains user, compositor and
Quickshell versions, and system PAM service presence. The compositor-confirmed
lock state comes from WlSessionLock, never a guessed process name. A six-second
staleness threshold is explicit in presentation; no reachability is inferred.

`Windows.qml` polls read-only clients/workspaces/monitors and reduces stable
address ordering. Window delegates use those addresses, retaining numeric
workspace IDs regardless of editable station labels. The validated action helper
constructs only whitelisted Hyprland Lua dispatches from checked addresses and
IDs. It never changes window rules or assigns applications. Preview loaders are
active only for visible cards in an open, unlocked command center.

`Operations.qml` serializes process argv requests, coalescing pending duplicate
labels, surfacing errors and continuing after failures. PipeWire and MPRIS use
Quickshell's native tracked service objects. A sleep guard uses logind's system
D-Bus, obtains a sleep delay inhibitor, requests lock via the same path-specific
IPC and releases the inhibitor after a secure acknowledgement. Logind can enforce
its own delay limit; errors are visible. Fixture mode blocks every mutation
entry point and never starts authentication, sleep guard, notifications, device
tracking, telemetry processes or compositor queries.

The greeter has an isolated static theme and imports no desktop services.
AuthForm is shared visual structure; Greetd and PamContext own actual prompts
and authentication in their separate entry points. Only backend success can
launch/unlock. Credentials are transient response arguments, not stored settings.

Installers generate manifests with original backup paths and installed hashes.
Preflight detects changed managed files before writing. Failures undo the current
transaction, preserving the original rollback history. Removal restores only
matching files; edited files and unresolved manifest entries survive for manual
restoration. User, greetd and Plymouth use independent manifests.
