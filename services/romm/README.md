# RomM

[RomM](https://github.com/rommapp/romm) is a library for the ROMs in `/mnt/Vault/Media/Games`, with covers, saves and play in the browser. It runs at `https://romm.comet-stork.ts.net`.

A game runs on the device of the player, not on minerva. Thus RomM does not use the GPU. The browser can play older consoles. For GameCube, Wii, PS2 and Xbox, see `services/romm-streaming`, which runs the game on minerva. You can also download the game, or use a client app such as Argosy (Android) or the Playnite plugin.

## First deploy

1. Merge the tailnet policy that has `tag:games` (homelab-private).
2. In the TrueNAS UI, create these datasets or folders. Do not create them with `zfs create`.
   - `/mnt/Fast/Configuration/romm/data`, with the folders `library/roms` and `library/bios` in it. Owner `1000:1000`, also for the folders in it.
   - `/mnt/Fast/Configuration/romm/redis`. Owner `1000:1000`.
   - `/mnt/Fast/Configuration/romm/postgresql/data` and `/mnt/Fast/Configuration/romm/postgresql/backups`
   - `/mnt/Fast/Configuration/tailscale/state-romm`
3. Make sure that the user 1000 can read `/mnt/Vault/Media/Games`.
4. In the tsidp UI (`https://idp.comet-stork.ts.net`), create a client with the redirect URI `https://romm.comet-stork.ts.net/api/oauth/openid`.
5. Set the values: `nu scripts/portainer-sync.nu config edit romm`.
   - `ROMM_OIDC_CLIENT_ID` and `ROMM_OIDC_CLIENT_SECRET`, from the tsidp client.
   - `ROMM_AUTH_SECRET_KEY` and `ROMM_DB_PASSWORD`, each from its own `openssl rand -hex 32`.
   - Optional, for more covers and descriptions: `ROMM_IGDB_CLIENT_ID`, `ROMM_IGDB_CLIENT_SECRET` and `ROMM_STEAMGRIDDB_API_KEY`.
6. Create the stack: `nu scripts/portainer-sync.nu create romm`.
7. Open RomM immediately and complete the setup wizard. It makes the first admin, with a password. Use an email address that is not your Tailscale one, because RomM does not connect a tsidp login to an account that has a password. Do not select new platforms, because the games are read-only. **Until the first admin exists, each person who can reach RomM can make an admin account.**
   Then log out, and log in with Tailscale. That account is a user. Log in as the admin again, and change its role to admin in the user settings.
8. Start a scan in the RomM UI.
9. Make sure that the `romm` node has `tag:container` and `tag:games` in the admin console. Without them, taildash does not show it.

Prometheus finds the sidecar and the probe from the labels in `docker-compose.yaml`, so Grafana needs no change.

## Add games

Put each game in the folder of its platform, for example `/mnt/Vault/Media/Games/gb/My Game.gb`. Then start a scan. RomM knows the folder names of ES-DE, Batocera and RetroBat. For a different name, add it to `system.platforms` in `/mnt/Fast/Configuration/romm/data/config/config.yml`.

RomM has only read access to the games, so an upload, a rename or a delete in its UI fails. Copy files to the share instead. This folder is also the game library of Moonfin in Jellyfin.

Homebrew console games from itch.io are ROM files, and work the same way. RomM can also hold PC games for download, but it does not stream them.

Some consoles need a BIOS. Put it in `/mnt/Fast/Configuration/romm/data/library/bios/<platform>`.

## Log in when tsidp is down

Log in with the password of the admin from the setup wizard.

## Backups

`romm_db_backup` makes a dump of the database each day. The saves of the players are files in `/mnt/Fast/Configuration/romm/data/assets`, and the dump does not contain them.
