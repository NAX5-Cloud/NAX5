"""Start a packaged launcher against loopback with no stored account."""
import os
import subprocess
import sys
import tempfile

with tempfile.TemporaryDirectory() as home:
    env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=home, XDG_DATA_HOME=home,
               NAX5_API_BASE_URL="http://127.0.0.1:1", NAX5_OPERATOR_MODE="0")
    command = sys.argv[1:]
    subprocess.run(command + ["--help"], env=env, check=True, timeout=30)
    with subprocess.Popen(command, env=env) as app:
        try:
            code = app.wait(timeout=12)
        except subprocess.TimeoutExpired:
            app.terminate()
            try:
                app.wait(timeout=5)
            except subprocess.TimeoutExpired:
                app.kill()
        else:
            raise SystemExit(f"Launcher exited during startup with status {code}")
