# Armrest

Armrest is the remote of the media room: a web app on the phones, and a server that drives the Shield, the Xbox,
the soundbar, the projector and Roon (github.com/WorldOfZero/armrest). It runs at
`https://armrest.comet-stork.ts.net`, on the tailnet and on the LAN, so guests on the Wi-Fi can use it too.

## Networks and HTTPS

The sidecar is on `roon-lan` (`192.168.1.215`), `tailnet-local` and the default network. Armrest shares its network
namespace. See [[services/music-assistant/README#Networks]] for the macvlan network.

Armrest serves HTTPS itself, on port 443 of the tailnet address and of the LAN address. Serve of the sidecar is empty.
Armrest gets the certificate of `armrest.comet-stork.ts.net` from tailscaled, over the LocalAPI socket in the
`tailscaled-socket` volume. `TS_PERMIT_CERT_UID` lets the user of the image (65532) get it. Port 8080 serves
`/healthz` and sends every other request to HTTPS.

Guests are not on the tailnet, so they cannot resolve the MagicDNS name. A local DNS record in UniFi points the same
name at the LAN address. The certificate is valid for the name, whatever the address.

minerva itself cannot reach `192.168.1.215` (kernel macvlan isolation). Test the LAN address from another device.

## First deploy

1. Make sure that `192.168.1.215` is free and outside the UniFi DHCP range (see [[services/roon/README#UniFi]]).
2. In the TrueNAS UI, create these datasets or folders, owned by `65532:65532`. Do not create them with
   `zfs create`.
   - `/mnt/Fast/Configuration/armrest`
   - `/mnt/Fast/Configuration/tailscale/state-armrest`
3. In Home Assistant, create a long-lived access token for a user named Armrest. Put it in the values file of
   `scripts/portainer-sync.nu` as `ARMREST_HASS_TOKEN`.
4. Create the stack: `nu scripts/portainer-sync.nu create armrest`. It needs `TS_AUTHKEY` (with `tag:media`) and
   `ARMREST_HASS_TOKEN`.
5. In UniFi:
   - Find the client with MAC `02:52:4f:4f:4e:04`. Name it "Armrest", and set **Fixed IP Address** to
     `192.168.1.215`.
   - Add a local DNS record (Settings, Routing, DNS): `armrest.comet-stork.ts.net`, A, `192.168.1.215`.
6. In Roon, Settings, Extensions: enable Armrest.
7. Write the NFC tag with `https://armrest.comet-stork.ts.net/`.
8. Optional, for the thumbnails of YouTube videos: in the Google Cloud console, create a project, enable the
   **YouTube Data API v3**, and create an API key (restrict it to that API). Put it in the values file as
   `ARMREST_YOUTUBE_KEY`. A search costs 100 of the 10,000 free units of a day, once for each video.
9. Optional, for Moonfin on the Shield (title, position and art): in Jellyfin, open Dashboard → API Keys, add a
   key named Armrest, and put it in the values file as `ARMREST_JELLYFIN_KEY`. The tailnet policy must let
   `tag:media` reach Jellyfin.
10. Pair with the Shield. Run this, look at the TV, and type the code that the Shield shows:

   ```sh
   sudo docker exec -it app-armrest /armrest pair -config /config/setup.yaml -state /state shield
   ```

   The pairing goes in `/mnt/Fast/Configuration/armrest/shield`, so it stays after a restart. Until the pairing,
   the Shield shows as offline on the remote.

If the log of `app-armrest` shows `permission denied` under `/state`, the folder is not owned by `65532:65532`:
run `sudo chown -R 65532:65532 /mnt/Fast/Configuration/armrest`.

If the log of `app-armrest` repeats `open /config/setup.yaml: no such file or directory`, the first deploy created
the container while it waited for the approval of the node, and a later start did not copy the config. Remove the
container (`sudo docker rm -f app-armrest`) and run `nu scripts/portainer-sync.nu redeploy armrest`.

Prometheus finds the sidecar and the probe from the labels in `docker-compose.yaml`, so Grafana needs no change.

## The setup

The setup of the room is the `setup` config in `docker-compose.yaml`. A change recreates the container. To find the
entity ids of Home Assistant, run the `entities` command of the image:

```sh
docker exec app-armrest /armrest entities -url http://192.168.1.88
```

The setup has only what Home Assistant and Armrest control now (2026-12-27):

| Device | Entity or address | Missing |
|---|---|---|
| Shield | `192.168.1.95` (fixed in UniFi), with the atvremote adapter of Armrest for keys, power, text and apps; `media_player.leona_stream` (Cast) for what plays now | — |
| Soundbar | `192.168.1.130`, with the Ambeo adapter of Armrest (its local API) | The HDMI inputs of the Shield and the Xbox |
| Roon | `192.168.1.212:9330`, zone "Home Audio" | — |
| Xbox | — | Home Assistant has the Xbox integration, but no console entity |
| Projector | — | It follows the soundbar over CEC. No integration yet |
