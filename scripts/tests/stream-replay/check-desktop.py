"""Decode generated Remote Play samples through a replay-only test build."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

media = Path(sys.argv[1]).resolve()
for profile in ("h264-720p30", "h265-1080p60"):
    with tempfile.TemporaryDirectory() as home:
        result = Path(home) / "result.json"
        env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=home, XDG_DATA_HOME=home,
                   NAX5_API_BASE_URL="http://127.0.0.1:1", NAX5_OPERATOR_MODE="1",
                   NAX5_REPLAY_SECONDS="6", NAX5_REPLAY_DIR=str(media / profile),
                   NAX5_REPLAY_RESULT=str(result), NAX5_REPLAY_DECODER="none",
                   NAX5_REPLAY_MIC="0", SDL_AUDIODRIVER="dummy", SDL_AUDIO_DRIVER="dummy")
        # Hosted Macs render in software and may drain queued frames well
        # after decoding has finished. Still require clean process shutdown.
        start = time.monotonic()
        limit = 180 if sys.platform == "darwin" else 50
        with subprocess.Popen(sys.argv[2:], env=env) as app:
            reported = False
            try:
                while app.poll() is None:
                    elapsed = time.monotonic() - start
                    if not reported and result.is_file() and result.stat().st_size:
                        print(profile, "decoder result at", round(elapsed, 2),
                              result.read_text(), flush=True)
                        reported = True
                    if elapsed >= limit:
                        raise subprocess.TimeoutExpired(app.args, limit)
                    time.sleep(.2)
                print(profile, "process exited at", round(time.monotonic() - start, 2), flush=True)
                if app.returncode:
                    raise subprocess.CalledProcessError(app.returncode, app.args)
            finally:
                if app.poll() is None:
                    app.kill()
        stats = json.loads(result.read_text())
        print(profile, stats, flush=True)
        sent = stats["video_sent"]
        if (stats["outcome"] != "completed" or stats["load_error"]
                or sent < (171 if profile == "h264-720p30" else 342)
                or stats["video_rejected_by_decoder"] or stats["decoded_frames"] < sent * .95
                or not stats["pulled_frames"] or stats["audio_sent"] < 100):
            raise SystemExit(f"{profile} replay failed")
