# Pomodoro Enforcer

A Pomodoro timer for sway/Wayland that actually forces you to take breaks.

## Problem

Standard Pomodoro timers rely on willpower to stop working when the timer
rings. For anyone with hyperfocus tendencies (ADHD, autism, etc.), this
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
                    ├─ first 4min: enforced lock (re-locks if you type password)
                    ├─ final 1min: password unlock allowed (you're ready? go)
                    ├─ USB key: override at any point during break
                    └─ timer expires → WORK (next cycle)
```

After every 4th work session, BREAK is 15 minutes (enforced for 14, unlockable for 1).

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
  "unlock_window": 60,
  "background_dir": "~/.config/pomodoro-enforcer/backgrounds",
  "background_blur": "10x3",
  "background_vignette": "0.3:0.5",
  "usb_override_path": "/mnt/override-key/unlock.token",
  "swaylock_extra_args": []
}
```

All durations in seconds. `unlock_window` controls how many seconds before
break end your password starts working again.

`background_dir`: drop landscape/nature photos here. The daemon picks one at
random per break. If empty, falls back to a blurred screenshot of your
desktop. `background_blur` and `background_vignette` control the screenshot
fallback effects.

Change via `pomoctl.py set <key> <value>`.

## Dependencies

- Python 3.8+ (no pip packages needed — stdlib only)
- swaylock
- notify-send (libnotify)
- systemd (user services)
- sway/Wayland

## Known Limitations

- During the enforced portion of breaks, there's a ~0.5s gap between user
  unlock and re-lock. This is by design — you'll see your desktop flash
  briefly, then lock again. The waybar tooltip shows when password unlock
  becomes available.
- During the unlock window (final 60s by default), your normal password
  ends the break immediately. This is the "I've genuinely rested, let me
  back" escape valve that doesn't require the USB key.
- The daemon must run as a user service (not root) to access your Wayland
  session and swaylock.
- `ProtectHome=read-only` in the service file means the daemon can't write
  anywhere in $HOME except the explicitly allowed state directory. If you
  change the state path, update the service file.
