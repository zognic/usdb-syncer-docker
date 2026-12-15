# Headless USDB Syncer (full Qt application in offscreen mode, with its web server)
FROM python:3.12-slim-bookworm

ARG USDB_SYNCER_VERSION=0.27.0

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      libgssapi-krb5-2 libgl1 libegl1 libva2 libva-drm2 libva-x11-2 libpipewire-0.3-0 \
      libportaudio2 libxkbcommon0 libxkbcommon-x11-0 libxcb-cursor0 libxcb-icccm4 \
      libxcb-keysyms1 libxcb-shape0 libxrandr2 libfontconfig1 \
      ffmpeg \
 && rm -rf /var/lib/apt/lists/*

# yt-dlp and deno (required by yt-dlp for YouTube) are dependencies of usdb_syncer
RUN python -m venv /opt/venv \
 && /opt/venv/bin/pip install --no-cache-dir "usdb_syncer==${USDB_SYNCER_VERSION}" keyrings.alt

ENV PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    QT_QPA_PLATFORM=offscreen \
    HOME=/config \
    XDG_CONFIG_HOME=/config/.config \
    XDG_DATA_HOME=/config/.local/share \
    XDG_CACHE_HOME=/config/.cache \
    XDG_RUNTIME_DIR=/tmp/xdg-runtime \
    DENO_DIR=/config/.cache/deno

COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chmod=644 configure.py /usr/local/lib/usdb-syncer/configure.py

# Build-time self test with fake credentials, as the runtime user: tools present,
# Qt loads offscreen, settings and keyring round-trip. USDB Syncer is not started.
COPY --chmod=644 selftest.py /tmp/selftest.py
RUN mkdir /tmp/home /tmp/home/secrets && chown -R 99:100 /tmp/home
USER 99:100
RUN HOME=/tmp/home XDG_CONFIG_HOME=/tmp/home/.config XDG_DATA_HOME=/tmp/home/.local/share \
    XDG_CACHE_HOME=/tmp/home/.cache python /tmp/selftest.py
USER root
RUN rm -rf /tmp/home /tmp/selftest.py /tmp/xdg-runtime
USER 99:100

EXPOSE 8080

# The web server binds to the detected local IP, not to 127.0.0.1
HEALTHCHECK --interval=60s --timeout=15s --start-period=15m --retries=3 \
  CMD ["python", "-c", "import socket, urllib.request as u; s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.connect(('10.255.255.255', 1)); u.urlopen(f'http://{s.getsockname()[0]}:8080/api/songs?limit=1', timeout=10)"]

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
