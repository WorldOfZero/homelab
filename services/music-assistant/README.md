# Music Assistant

Music Assistant plays the music of Jellyfin on the speakers of the home: the Bluesound devices (BluOS and
AirPlay 2) and the Sennheiser AMBEO Soundbar Max (AirPlay 2 and Chromecast). It runs at
`https://music-assistant.comet-stork.ts.net`. See [[add-music-assistant-stack]].

## Networks

The sidecar is on three networks, and Music Assistant shares its network namespace:

| Network | Why |
|---|---|
| `roon-lan` (`192.168.1.214`) | mDNS discovery of the speakers, and the address from which the speakers pull the streams |
| `tailnet-local` and the tailnet | Jellyfin at `https://jellyfin.comet-stork.ts.net`, which has no LAN port, and Serve for the web UI |
| `default` | The default network of the stack |

`roon-lan` is the macvlan network of the Roon stack (`roon-server_roon-lan` in Docker: the Portainer stack is named `roon-server`). Docker allows only one macvlan
network on `eno1`, so this stack joins that network as an external network. The Roon stack does not change. Deploy
the Roon stack first. While this stack is up, Docker cannot remove `roon-server_roon-lan`, so a change to that network
needs this stack down first.

Music Assistant does not use host networking. Host networking caused Roon to crash on minerva (see
[[diagnose-roon-disconnects]]), and a macvlan address shows only the LAN to the speakers.

minerva itself cannot reach `192.168.1.214` (kernel macvlan isolation). Test the LAN address from another device.

## First deploy

1. Make sure that `192.168.1.214` is free and outside the UniFi DHCP range, as for the Roon addresses (see
   [[services/roon/README#UniFi]]).
2. In the TrueNAS UI, create these datasets or folders. Do not create them with `zfs create`.
   - `/mnt/Fast/Configuration/music-assistant`
   - `/mnt/Fast/Configuration/tailscale/state-music-assistant`
3. Create the stack: `nu scripts/portainer-sync.nu create music-assistant`. It needs only `TS_AUTHKEY`.
4. In UniFi, find the client with MAC `02:52:4f:4f:4e:03`. Name it "Music Assistant", and set **Fixed IP
   Address** to `192.168.1.214`.

Prometheus finds the sidecar and the probe from the labels in `docker-compose.yaml`, so Grafana needs no change.

## Configure Music Assistant

1. Open `https://music-assistant.comet-stork.ts.net`, and create the admin user.
2. In **Settings → Core → Streamserver**, set **Published IP address** to `192.168.1.214`. Music Assistant can
   select the address of the `default` network, and the speakers cannot reach that address.
3. In **Settings → Providers**, add **Jellyfin** with the server `https://jellyfin.comet-stork.ts.net` and a
   Jellyfin user. Let the first library sync complete.
4. Add the player providers **Bluesound**, **AirPlay** and **Google Cast**. A Bluesound device can show as two
   players: one of BluOS and one of AirPlay.

## Groups

| Group | Players | Audio |
|---|---|---|
| Only Bluesound devices | A sync group of the BluOS players | Full resolution |
| The soundbar and Bluesound devices | A sync group of the AirPlay players only | Lossless, 16-bit/44.1 kHz |

Do not use a universal group for a group of two brands. A universal group does not keep the speakers in sync.

For music, turn off the Ambeo mode of the soundbar in the Sennheiser Smart Control app. The soundbar reports its
latency to AirPlay, so its processing delay must not move it out of sync. Test this with music that has sharp
drum hits.
