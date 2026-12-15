"""Prepare keyring backend, settings and credentials for USDB Syncer."""

import os
import sys
from pathlib import Path

secrets = Path(sys.argv[1])
config_home = Path(os.environ["XDG_CONFIG_HOME"])

keyringrc = config_home / "python_keyring" / "keyringrc.cfg"
if not keyringrc.exists():
    keyringrc.parent.mkdir(parents=True, exist_ok=True)
    keyringrc.write_text(
        "[backend]\ndefault-keyring=keyrings.alt.file.PlaintextKeyring\n"
    )

from PySide6.QtCore import QCoreApplication  # noqa: E402

app = QCoreApplication(sys.argv[:1])
app.setOrganizationName("bohning")
app.setApplicationName("usdb_syncer")

import usdb_syncer.gui  # noqa: E402,F401  (resolves a circular import, as the app does)
from usdb_syncer import settings  # noqa: E402

# Defaults are written once, through USDB Syncer's own setters (it stores booleans as
# integers, so a hand-written "true" would be ignored). Later changes are preserved.
if not (config_home / "bohning" / "usdb_syncer.conf").exists():
    settings.set_song_dir(Path("/songs"))
    settings.set_webserver_auto_start(True)
    settings.set_webserver_port(8080)
    settings.set_webserver_show_nonlocal_songs(True)
    settings.set_webserver_allow_downloading(True)
    settings.set_webserver_title("USDB Karaoke")

username = (secrets / "usdb_user").read_text().strip()
password = (secrets / "usdb_pass").read_text().rstrip("\r\n")
if not username or not password:
    sys.exit("ERROR: usdb_user or usdb_pass is empty")

settings.set_usdb_auth(username, password)
if settings.get_usdb_auth() != (username, password):
    sys.exit("ERROR: credentials could not be read back from the keyring")
print("Configuration ready, credentials loaded into the keyring.")
