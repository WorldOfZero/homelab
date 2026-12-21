# Audiobookshelf

[Audiobookshelf](https://www.audiobookshelf.org/) serves audiobooks and podcasts at `https://audiobookshelf.comet-stork.ts.net`. The phone apps can download books for offline listening and sync the progress back.

## First deploy

1. In the TrueNAS UI, create the datasets or folders below. Do not create them with `zfs create`.
   - `/mnt/Vault/Media/EBooks/Audiobooks` and `/mnt/Vault/Media/Podcasts` for the media.
   - `/mnt/Fast/Configuration/audiobookshelf/config` and `/mnt/Fast/Configuration/audiobookshelf/metadata`.
   - `/mnt/Fast/Configuration/tailscale/state-audiobookshelf`.
2. Add the stack in Portainer from `services/audiobookshelf/docker-compose.yaml`, with the shared `TS_AUTHKEY` variable.
3. In the Tailscale admin console, add `tag:audiobooks` to the node, and keep `tag:container`. With `tag:audiobooks`, the people in `group:audiobook-users` see the tile and reach the app, and the Taildash search provider can reach it. The shared `TS_AUTHKEY` gives only `tag:container`.
4. Open the site and create the root user. Add a library for `/audiobooks` and a podcast library for `/podcasts`.

Put each book in its own folder, as `Author/Title/` or `Author/Series/Title/`. Audiobookshelf reads the folder names when the files have no tags.

## Backups

Audiobookshelf makes a daily backup of its database into `/metadata/backups`, which is on the `Fast` pool. Set the schedule and the number to keep under **Settings → Backups**.
