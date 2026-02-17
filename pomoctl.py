#!/usr/bin/env python3
"""
pomoctl — CLI control for pomodoro-enforcer daemon.

Usage:
  pomoctl status       Show current state
  pomoctl start        Start Pomodoro cycles
  pomoctl stop         Stop and reset
  pomoctl pause        Pause current work session
  pomoctl resume       Resume paused session
  pomoctl skip         Skip current phase
  pomoctl toggle       Toggle on/off
  pomoctl waybar       Output waybar JSON (used by waybar module)
  pomoctl config       Show configuration
  pomoctl set K V      Set config key K to value V
"""

import asyncio
import json
import os
import sys
from pathlib import Path

RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"))
SOCKET_PATH = RUNTIME_DIR / "pomodoro-enforcer.sock"


async def send_command(command: str) -> dict:
    try:
        reader, writer = await asyncio.open_unix_connection(str(SOCKET_PATH))
        writer.write((command + "\n").encode())
        await writer.drain()
        data = await asyncio.wait_for(reader.readline(), timeout=5)
        writer.close()
        await writer.wait_closed()
        return json.loads(data.decode())
    except FileNotFoundError:
        return {"error": "daemon not running (socket not found)"}
    except ConnectionRefusedError:
        return {"error": "daemon not responding (connection refused)"}
    except asyncio.TimeoutError:
        return {"error": "daemon timeout"}


def main():
    if len(sys.argv) < 2:
        print(__doc__.strip())
        sys.exit(1)

    command = " ".join(sys.argv[1:])
    result = asyncio.run(send_command(command))

    # Special handling for waybar output (raw JSON, no formatting)
    if sys.argv[1] == "waybar":
        print(json.dumps(result))
        sys.exit(0)

    # Pretty-print for humans
    if "error" in result:
        print(f"Error: {result['error']}", file=sys.stderr)
        sys.exit(1)
    else:
        print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
