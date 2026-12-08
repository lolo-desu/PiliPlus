#!/usr/bin/env python3
"""Records an uninterrupted iOS Simulator H.264 MP4 demo video with proper
SIGINT handling. Waits for Flutter cold boot ('SIM_DEMO: screen=') BEFORE
starting recordVideo so the MP4 captures the entire interactive demo cleanly
(with zero 60-second splash screen wasted inside the recording window)."""

from __future__ import annotations

import functools
import http.server
import os
import select
import signal
import subprocess
import sys
import threading
import time


def _restore_sigint() -> None:
    signal.signal(signal.SIGINT, signal.SIG_DFL)


def _start_local_media_server(port: int = 18765) -> http.server.ThreadingHTTPServer:
    handler = functools.partial(
        http.server.SimpleHTTPRequestHandler,
        directory=os.getcwd(),
    )
    server = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)
    t = threading.Thread(target=server.serve_forever, daemon=True)
    t.start()
    print(f"[http] Serving local demo media on http://127.0.0.1:{port}/", flush=True)
    return server


def _stop_recorder(rec: subprocess.Popen | None) -> None:
    if rec is None or rec.poll() is not None:
        return
    print("[recorder] Sending SIGINT to finalize MP4...", flush=True)
    try:
        rec.send_signal(signal.SIGINT)
        rec.wait(timeout=20)
        print(f"[recorder] Finalized cleanly (exit={rec.returncode})", flush=True)
    except subprocess.TimeoutExpired:
        print("[recorder] SIGINT timed out after 20s; terminating...", flush=True)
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
    server = _start_local_media_server(18765)
    rec: subprocess.Popen | None = None

    try:
        subprocess.run(
            ["xcrun", "simctl", "terminate", udid, bundle_id],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        time.sleep(2.0)
        subprocess.run(
            ["xcrun", "simctl", "ui", udid, "appearance", mode],
            check=True,
        )
        time.sleep(2.0)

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
        print(
            f"[{mode}] Launch: {launch.stdout.strip()} {launch.stderr.strip()}",
            flush=True,
        )

        # Wait up to 90s for Flutter boot ('SIM_DEMO: screen='), then record up
        # to 140s until 'SIM_DEMO_EVENT:DONE' fires.
        deadline = time.time() + 210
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
                if rec is None and (
                    "SIM_DEMO: screen=" in line or "SIM_DEMO_EVENT:HOME_READY" in line
                ):
                    print(f"[{mode}] Flutter ready — starting H.264 recordVideo -> {video_out}", flush=True)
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
                    deadline = min(deadline, time.time() + 145)
                if "SIM_DEMO_EVENT:DONE" in line:
                    time.sleep(1.5)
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
    finally:
        server.shutdown()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
