# usdb-syncer-docker

Run [USDB Syncer](https://github.com/bohning/usdb_syncer) headless in Docker, with its built-in web interface and HTTP API. Search the [USDB](https://usdb.animux.de) catalog and download UltraStar songs to a folder on your server.

It runs the full Qt application in `offscreen` mode: the `serve` subcommand does not sync the catalog and does not run the Qt event loop that downloads rely on.

> [!WARNING]
> **The web interface and the API have no authentication.** Anyone who can reach the port can start downloads. Keep it on your local network and never forward the port to the Internet.

## Requirements

- Docker on an x86_64 host (tested on Unraid 7.2 with Docker 27)
- A USDB account. Use a password that you do not use anywhere else.

## Installation

The container runs as `99:100` (`nobody:users` on Unraid). All three folders must be accessible to that user.

```bash
git clone https://github.com/zognic/usdb-syncer-docker.git
cd usdb-syncer-docker

mkdir -p config/.local/share/python_keyring songs secrets
printf '%s' 'your-usdb-username' > secrets/usdb_user
read -rs USDB_PASS && printf '%s' "$USDB_PASS" > secrets/usdb_pass; unset USDB_PASS   # type the password, press Enter

sudo chown -R 99:100 config songs secrets
sudo chmod 700 config secrets
sudo chmod 400 secrets/usdb_user secrets/usdb_pass

BIND_ADDRESS=192.168.1.100 docker compose up -d --build   # use the LAN IP of your server
```

Then open `http://192.168.1.100:8095/`.

## Settings

| Variable | Default | Description |
|---|---|---|
| `BIND_ADDRESS` | `127.0.0.1` | Host address the port is published on |
| `HOST_PORT` | `8095` | Host port (the container always listens on 8080) |
| `CONFIG_DIR` | `./config` | Settings, database and logs. Must contain `.local/share/python_keyring/` |
| `SONGS_DIR` | `./songs` | Downloaded songs, one `Artist - Title` folder per song |
| `SECRETS_DIR` | `./secrets` | Folder with the `usdb_user` and `usdb_pass` files |

## Unraid

1. Build the image on the server: `docker build -t usdb-syncer:0.27.0 .`
2. Create the folders and secret files used in `unraid/my-usdb-syncer.xml` (owner `99:100`), including `.local/share/python_keyring/` inside the config folder.
3. Copy the template to `/boot/config/plugins/dockerMan/templates-user/` and replace `192.168.1.100` with the IP of your server (in `ExtraParams` and `WebUI`).

The template is provided as a starting point: the container has been tested with the equivalent `docker run` options, not by creating it from the Unraid UI.

## First start and catalog updates

On first start, USDB Syncer downloads the catalog (about 29,000 songs, usually around a minute). Searches return `[]` or may time out until it is ready.

The catalog is only synced when USDB Syncer starts. Restart the container once a day to get new songs, for example with cron: `30 5 * * * docker restart usdb-syncer`.

## API

```bash
curl 'http://192.168.1.100:8095/api/songs?search=queen&limit=5'   # search
curl -X POST http://192.168.1.100:8095/api/songs/3715/download    # start a download
curl http://192.168.1.100:8095/api/songs/3715/download            # download status
```

## Security notes

- Credentials are read from files mounted read-only. They are not stored in the image or in environment variables.
- USDB Syncer needs a keyring. The plaintext `keyrings.alt` keyring lives on a tmpfs and is rebuilt on every start. The entrypoint refuses to start if that path is not a tmpfs.
- Non-root user, read-only root filesystem, all capabilities dropped, `no-new-privileges`.

## License

[GPL-3.0](LICENSE), like USDB Syncer, which is developed by its own [authors](https://github.com/bohning/usdb_syncer). This project is not affiliated with USDB Syncer or USDB.

Most songs are protected by copyright. You are responsible for respecting copyright and the terms of service of the sites media is downloaded from.
