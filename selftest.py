"""Build-time self test, run with fake credentials. Does not start USDB Syncer."""

import os
import shutil
import subprocess
import sys
from pathlib import Path

home = Path(os.environ["HOME"])
os.makedirs(os.environ["XDG_RUNTIME_DIR"], mode=0o700, exist_ok=True)

for tool in ("ffmpeg", "ffprobe", "yt-dlp", "deno", "usdb_syncer"):
    assert shutil.which(tool), f"{tool} not found"
    print("found", tool)

(home / "secrets" / "usdb_user").write_text("fake-user")
(home / "secrets" / "usdb_pass").write_text("fake pass %#\\ value")
configure = [sys.executable, "/usr/local/lib/usdb-syncer/configure.py", str(home / "secrets")]
subprocess.run(configure, check=True)

# Read everything back in a fresh process, the way USDB Syncer will
check = """
from PySide6 import QtWidgets
app = QtWidgets.QApplication([])
app.setOrganizationName("bohning"); app.setApplicationName("usdb_syncer")
import usdb_syncer.gui.mw
from usdb_syncer import settings as s
assert str(s.get_song_dir()) == "/songs"
assert s.get_webserver_auto_start() is True
assert s.get_webserver_port() == 8080
assert s.get_webserver_show_nonlocal_songs() is True
assert s.get_webserver_allow_downloading() is True
assert s.get_webserver_title() == "USDB Karaoke"
assert s.get_usdb_auth() == ("fake-user", "fake pass %#\\\\ value")
print("Qt offscreen, settings and keyring: OK")
"""
subprocess.run([sys.executable, "-c", check], check=True)
