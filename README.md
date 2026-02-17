# Waymodoro Lock - a Pomodoro enforcer

A Pomodoro timer for sway/Wayland that actually forces you to take breaks.

## Problem

Standard Pomodoro timers rely on willpower to stop working when the timer
rings. For anyone with hyperfocus tendencies, this
doesn't work — "just one more thing" loops eat hours.

## Solution

This daemon **locks your screen** during breaks using swaylock. You cannot
dismiss it with your normal password — if you unlock it, the daemon
immediately re-locks. The only ways to end a break early:

1. Wait for the timer to expire (intended behavior)
2. Walk across the house, find your USB override key, plug it in (intentional
   physical friction that breaks the hyperfocus loop)

## Architecture

```
┌─────────────────────────────────────────────────────┐
│  pomodoro-daemon.py (systemd user service)          │
│                                                     │
│  ┌──────────┐  ┌──────────┐  ┌──────────────────┐  │
│  │ Phase    │  │ swaylock │  │ USB override     │  │
│  │ machine  │→ │ guard    │  │ poller           │  │
│  │          │  │ (re-lock │  │ (/mnt/override-  │  │
│  │ WORK →   │  │  on      │  │  key/unlock.     │  │
│  │ GRACE →  │  │  unlock) │  │  token)          │  │
│  │ BREAK →  │  └──────────┘  └──────────────────┘  │
│  │ repeat   │                                       │
│  └──────────┘                                       │
│       ↕ unix socket                                 │
│  ┌──────────────────────────────────────────────┐   │
│  │ state.json (written every 1s for waybar)     │   │
│  └──────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────┘
         ↕                              ↕
  ┌──────────────┐            ┌──────────────────┐
  │ pomoctl.py   │            │ waybar module    │
  │ (CLI)        │            │ (polls state or  │
  │              │            │  socket every 1s)│
  └──────────────┘            └──────────────────┘
```

## Phase Machine

```
  IDLE ──start──→ WORK (25min)
                    │
                    ↓ timer expires
                  GRACE (30s, "save your work!" notification)
                    │
                    ↓ timer expires
                  BREAK (screen locked)
                    │
                    ├─ timer expires → WORK (next cycle)
                    └─ USB key detected → WORK (next cycle, override logged)
```

After every 4th work session, BREAK is 15 minutes instead of 5.

## Files

| File | Destination | Purpose |
|------|-------------|---------|
| `pomodoro-daemon.py` | `~/.local/bin/` | Main daemon |
| `pomoctl.py` | `~/.local/bin/` | CLI control |
| `pomodoro-waybar.py` | `~/.local/bin/` | Waybar module |
| `pomodoro-enforcer.service` | `~/.config/systemd/user/` | Systemd unit |
| `99-pomodoro-override.rules` | `/etc/udev/rules.d/` | USB auto-mount |
| `waybar-module.jsonc` | Merge into waybar config | Waybar module config |
| `waybar-pomodoro.css` | Append to waybar style.css | Module styling |

## CLI

```
pomoctl.py status          # current state as JSON
pomoctl.py start           # begin pomodoro cycles
pomoctl.py stop            # stop, reset to idle
pomoctl.py pause           # pause work session (cannot pause breaks)
pomoctl.py resume          # resume paused session
pomoctl.py skip            # skip current phase
pomoctl.py toggle          # start if idle, stop if running
pomoctl.py config          # show config
pomoctl.py set KEY VALUE   # change config (persists to disk)
```

## Waybar Integration

The module shows:

| State | Display | Color |
|-------|---------|-------|
| Disabled | `🍅 off` | grey |
| Idle | `🍅 ready` | grey |
| Working | `🍅 MM:SS` | green |
| Grace | `⏸️ MM:SS` (blinking) | amber |
| Break | `☕ MM:SS` | cyan |
| Paused | `🍅 ⏸ MM:SS` | dark grey |

Click actions: left = toggle, right = skip, middle = pause/resume.

## Configuration

Stored at `~/.config/pomodoro-enforcer/config.json`:

```json
{
  "work_duration": 1500,
  "short_break": 300,
  "long_break": 900,
  "cycles_before_long": 4,
  "grace_period": 30,
  "usb_override_path": "/mnt/override-key/unlock.token",
  "swaylock_extra_args": []
}
```

All durations in seconds. Change via `pomoctl.py set <key> <value>`.

## Dependencies

- Python 3.8+ (no pip packages needed — stdlib only)
- swaylock
- notify-send (libnotify)
- systemd (user services)
- sway/Wayland

## Known Limitations

- The re-lock strategy means there's a ~0.5s window between user unlock and
  re-lock. This is intentional friction — if you're physically at your
  keyboard furiously typing your password to unlock during a 5-minute break,
  that's a signal to use the USB key and take a walk instead.
- The daemon must run as a user service (not root) to access your Wayland
  session and swaylock.
- `ProtectHome=read-only` in the service file means the daemon can't write
  anywhere in $HOME except the explicitly allowed state directory. If you
  change the state path, update the service file.
