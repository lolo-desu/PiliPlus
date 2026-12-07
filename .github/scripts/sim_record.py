#!/usr/bin/env python3
"""Streams iOS Simulator Runner logs, captures milestone PNGs on SIM_DEMO_EVENT,
and exits cleanly when SIM_DEMO_EVENT:DONE fires (or timeout elapses)."""

import select
import subprocess
import sys
import time


def main() -> int:
    if len(sys.argv) < 3:
        print("Usage: sim_record.py <DEVICE_UDID> <dark|light>", file=sys.stderr)
        return 2

    udid = sys.argv[1]
    mode = sys.argv[2]

    proc = subprocess.Popen(
        [
            "xcrun",
            "simctl",
            "spawn",
            udid,
            "log",
            "stream",
            "--style",
            "compact",
            "--predicate",
            'process == "Runner"',
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )

    deadline = time.time() + 110
    captured = set()
    tags = {
        "SIM_DEMO_EVENT:HOME_READY": f"ios_sim_home_{mode}.png",
        "SIM_DEMO_EVENT:VIDEO_READY": f"ios_sim_video_{mode}.png",
        "SIM_DEMO_EVENT:CONTROLS_SHOWN": f"ios_sim_controls_{mode}.png",
        "SIM_DEMO_EVENT:COMMENTS_READY": f"ios_sim_comments_{mode}.png",
        "SIM_DEMO_EVENT:MID_DRAG": f"ios_sim_middrag_{mode}.png",
    }

    try:
        while time.time() < deadline:
            ready, _, _ = select.select([proc.stdout], [], [], 1.0)
            if not ready:
                continue
            line = proc.stdout.readline()
            if not line:
                break
            if (
                "SIM_DEMO" in line
                or "EXCEPTION" in line
                or "StackOverflow" in line
                or "improper use of a GetX" in line
            ):
                print(f"[{mode}] {line.strip()}", flush=True)
            for tag, fname in tags.items():
                if tag in line and tag not in captured:
                    captured.add(tag)
                    subprocess.run(
                        ["xcrun", "simctl", "io", udid, "screenshot", fname],
                        check=False,
                    )
                    print(f"[{mode}] Captured {fname}", flush=True)
            if "SIM_DEMO_EVENT:DONE" in line:
                time.sleep(0.8)
                break
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except Exception:
            proc.kill()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
