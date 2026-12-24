# Immich

[Immich](https://immich.app/) keeps photos and videos at `https://immich.comet-stork.ts.net`. The phone apps back up the camera roll automatically.

## First deploy

1. In the TrueNAS UI, create these datasets or folders. Do not create them with `zfs create`.
   - `/mnt/Vault/Media/Immich` for the originals.
   - `/mnt/Fast/Configuration/immich/` with `postgres`, `thumbs`, `encoded-video` and `model-cache` in it. The database must be on a local pool, not a network share.
   - `/mnt/Fast/Configuration/tailscale/state-immich`.
2. Add the stack in Portainer from `services/immich/docker-compose.yaml`, with the shared `TS_AUTHKEY` and a new `IMMICH_DB_PASSWORD` (letters and digits only).
3. In the Tailscale admin console, add `tag:photos` to the node, and keep `tag:container`. With `tag:photos`, the people in `group:photo-users` see the tile and reach the app, and the Taildash search provider can reach it. The shared `TS_AUTHKEY` gives only `tag:container`.
4. Open the site and create the admin user.
5. Under **Administration > Video transcoding**, set hardware acceleration to **NVENC**.

## Machine learning

Face recognition and smart search run on the GPU (the `-cuda` image of `machine-learning`), which Jellyfin, Ollama and Sunshine share. The models unload after 10 minutes with no requests (`MACHINE_LEARNING_MODEL_TTL`). After the change from the CPU, run **Administration > Jobs > Smart Search** and **Face Detection** with **All** to index the library again on the GPU. Check that it uses the GPU with `sudo docker exec immich-machine-learning nvidia-smi` while a job runs.

## Existing photos

To show photos that already sit in a folder, without copying them, mount the folder read-only into `application` (for example `/mnt/Vault/Media/Photos:/external/photos:ro`) and add it under **Administration > External libraries**.

## Login with tsidp

Immich has OAuth login. Create a client in the tsidp UI with the redirect URIs `https://immich.comet-stork.ts.net/auth/login`, `https://immich.comet-stork.ts.net/user-settings` and `app.immich:///oauth-callback`. Then, under **Administration > Authentication settings > OAuth**, set the issuer URL `https://idp.comet-stork.ts.net`, the client ID and the secret. Keep password login on as the way in when tsidp is down.

## Backups

Immich writes a daily database dump to `/data/backups`, on the `Vault` pool next to the originals. The originals and the dumps are not copied off minerva.

## Upgrades

Pin all images to the same release, and read the release notes first. The database image changes between some releases.
