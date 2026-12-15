#!/bin/sh
set -eu

# Match the permissions used on the ROMs share
umask 000

keyring_dir="$XDG_DATA_HOME/python_keyring"

# Fail closed: the plaintext keyring must never be written to persistent storage
if ! awk -v d="$keyring_dir" '$2 == d && $3 == "tmpfs" { found = 1 } END { exit !found }' /proc/mounts; then
    echo "ERROR: $keyring_dir is not a tmpfs mount, refusing to store the password on disk." >&2
    exit 1
fi

mkdir -p -m 700 "$XDG_RUNTIME_DIR"

( umask 077; python /usr/local/lib/usdb-syncer/configure.py /run/secrets )

exec usdb_syncer
