"""Decode generated Remote Play samples through a replay-only test build."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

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
        try:
            subprocess.run(sys.argv[2:], env=env, check=True,
                           timeout=180 if sys.platform == "darwin" else 50)
        except subprocess.TimeoutExpired:
            if result.is_file():
                print(profile, "before timeout", result.read_text(), flush=True)
            raise
        stats = json.loads(result.read_text())
        print(profile, stats, flush=True)
        sent = stats["video_sent"]
        if (stats["outcome"] != "completed" or stats["load_error"]
                or sent < 100 or stats["decoded_frames"] < sent * .95
                or stats["audio_sent"] < 100):
            raise SystemExit(f"{profile} replay failed")
