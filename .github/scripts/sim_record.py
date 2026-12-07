#!/usr/bin/env python3
"""Records an iOS Simulator MP4 demo video with proper SIGINT handling (avoiding
non-interactive bash's POSIX SIG_IGN on background '&' jobs), launches the app,
streams Runner logs to capture milestone PNGs on SIM_DEMO_EVENT, and cleanly
finalizes the H.264 MP4 when SIM_DEMO_EVENT:DONE fires."""

import os
import select
import signal
import subprocess
import sys
import time


def _restore_sigint() -> None:
    signal.signal(signal.SIGINT, signal.SIG_DFL)


def _stop_recorder(rec: subprocess.Popen) -> None:
    if rec.poll() is not None:
        return
    print("[recorder] Sending SIGINT to finalize MP4...", flush=True)
    try:
        rec.send_signal(signal.SIGINT)
        rec.wait(timeout=15)
        print(f"[recorder] Finalized cleanly (exit={rec.returncode})", flush=True)
    except subprocess.TimeoutExpired:
        print("[recorder] SIGINT timed out after 15s; sending SIGTERM...", flush=True)
        rec.terminate()
        try:
            rec.wait(timeout=5)
        except subprocess.TimeoutExpired:
            rec.kill()
            rec.wait(timeout=5)


def main() -> int:
    if len(sys.argv) < 5:
        print(
            "Usage: sim_record.py <DEVICE_UDID> <BUNDLE_ID> <dark|light> <VIDEO_OUT>",
            file=sys.stderr,
        )
        return 2

    udid, bundle_id, mode, video_out = sys.argv[1:5]

    subprocess.run(
        ["xcrun", "simctl", "terminate", udid, bundle_id],
        check=False,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    subprocess.run(["xcrun", "simctl", "ui", udid, "appearance", mode], check=True)
    time.sleep(1.0)

    # Start video recording with SIGINT restored to SIG_DFL so SIGINT cleanly
    # stops recording and writes the MP4 moov atom.
    rec = subprocess.Popen(
        [
            "xcrun",
            "simctl",
            "io",
            udid,
            "recordVideo",
            "--codec=h264",
            "--force",
            video_out,
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        preexec_fn=_restore_sigint,
    )

    log_proc = subprocess.Popen(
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

    time.sleep(0.5)
    launch = subprocess.run(
        ["xcrun", "simctl", "launch", udid, bundle_id],
        capture_output=True,
        text=True,
        check=False,
    )
    print(f"[{mode}] Launch: {launch.stdout.strip()} {launch.stderr.strip()}", flush=True)

    deadline = time.time() + 105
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
            ready, _, _ = select.select([log_proc.stdout], [], [], 1.0)
            if not ready:
                continue
            line = log_proc.stdout.readline()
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
                time.sleep(1.0)
                break
    finally:
        log_proc.terminate()
        try:
            log_proc.wait(timeout=5)
        except Exception:
            log_proc.kill()
        _stop_recorder(rec)

    if os.path.exists(video_out):
        sz = os.path.getsize(video_out)
        print(f"[{mode}] Video written: {video_out} ({sz:,} bytes)", flush=True)
    else:
        print(f"[{mode}] WARNING: Video file missing: {video_out}", flush=True)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
