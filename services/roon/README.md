# Roon Server

RoonServer in Docker, with its database on the Fast NVMe pool (`/mnt/Fast/Configuration/roon`)
and music read from `/mnt/Vault/Media/Music`.

## Why macvlan and not host networking

Roon bundles its own .NET runtime, and that runtime's network-interface enumeration crashes
the whole server with `System.ArgumentException: An invalid IP address was specified`
([dotnet/runtime#49515](https://github.com/dotnet/runtime/issues/49515)) when interfaces
change during enumeration. With `network_mode: host` on minerva (~40 containers creating and
destroying veth interfaces), that race fired constantly: the server crash-looped and every
Roon remote disconnected on each crash. See [[diagnose-roon-disconnects]].

On a macvlan network the container has its own MAC and IP directly on the LAN, so:

- Roon's runtime sees only `eth0` + `lo` — stable, no crash trigger.
- Multicast discovery and RAAT streaming keep working (macvlan is plain L2 on the LAN).

## Deploying

The network values are in the compose file. They are not secret, so they are in git. The only
Portainer variable of this stack is `TAILDASH_SEARCH_AUTHKEY`, for the first start of
[[#Taildash search]]:

| Value | Setting | How to check it |
|---|---|---|
| LAN interface | `parent: eno1` | `ip route get 192.168.1.1` on minerva, the `dev` field |
| Subnet and gateway | `192.168.1.0/24`, `192.168.1.1` | the same command, the `src` address |
| Container address | `ipv4_address: 192.168.1.212` | must be outside the UniFi DHCP range (see below) |
| Address of Taildash search | `ipv4_address: 192.168.1.213` | must be free and outside the UniFi DHCP range |

Roon remotes connect to `192.168.1.212`, not to the address of minerva.

## UniFi

The container has its own MAC address on the LAN, so UniFi shows it as a separate client. The
compose file pins the MAC to `02:52:4f:4f:4e:01`. Without a fixed MAC, each container recreate
can create a new MAC, and UniFi shows a new unknown client each time. `02` marks the address as
locally administered, so it cannot be the same as the MAC of real hardware.

Configure the router once:

1. In **Settings → Networks → (LAN) → DHCP**, make sure that the DHCP range does not include
   `192.168.1.212`. For example, end the range at `.199`. UniFi never gives an address outside
   the range to a client.
2. After the first deploy, find the client with MAC `02:52:4f:4f:4e:01` in the client list.
   Name it "Roon Core", and set **Fixed IP Address** to `192.168.1.212`. This records the
   address in UniFi, so that nobody gives it to a different device.

## Taildash search

The service `taildash-search` is the Roon search provider of Taildash. It joins the tailnet as the node
`roon-search` with `tag:provides-search` and `tag:media`, and finds the zones and the music of Roon in the
search box of the dashboard. Each person who can reach the node can also play music in each zone. The
provider logs each action with the tailnet login of the person.

It is a Roon extension: it connects to the Core at `ROON_CORE=192.168.1.212:9330` with a WebSocket. It is on
the `roon-lan` macvlan with its own address, `192.168.1.213`, and MAC `02:52:4f:4f:4e:02`, because a container
on the normal Docker networks of minerva cannot reach a macvlan address of the same host. The macvlan also
gives tsnet its outbound internet through the LAN gateway (IPv4 only).

First start:

1. Make sure that `192.168.1.213` is free and outside the UniFi DHCP range, as for `.212` (see
   [[#UniFi]]). After the first deploy, name the client with MAC `02:52:4f:4f:4e:02` "Roon search", and set
   its **Fixed IP Address** to `192.168.1.213`.
2. Make the state folder, owned by the user of the image:

   ```bash
   sudo mkdir -p /mnt/Fast/Configuration/roon/taildash-search
   sudo chown 65532:65532 /mnt/Fast/Configuration/roon/taildash-search
   ```

3. Set `TAILDASH_SEARCH_AUTHKEY` in the Portainer stack variables: a Tailscale auth key that allows
   `tag:provides-search` and `tag:media` (see `ENVIRONMENT.md`). Only the first start needs it.
4. Deploy the stack. The log of `taildash-search-roon` says "waiting for approval in Roon → Settings →
   Extensions". Until then, the provider gives no results.
5. In Roon, open **Settings → Extensions**, and select **Enable** for **TailDash search**. The provider
   keeps the token of the Core in `roon.json` in the state folder, so a restart needs no new approval.

## Known limitations

- **IPv6 is off in the container.** The macvlan network has only IPv4. With IPv6 on, Roon
  tried to connect to the IPv6 addresses of Qobuz, failed with `Network is unreachable`, and
  did not try IPv4, so Qobuz tracks stopped. The `sysctls` in the compose file turn IPv6 off,
  so Roon uses only IPv4. To use IPv6, configure an IPv6 subnet on the macvlan network first.

- **minerva itself cannot reach the container** (kernel macvlan isolation). Roon doesn't
  need it — remotes and audio endpoints are other LAN devices, and music arrives through the
  bind mount. Remember it when debugging: `curl` from the host will fail while every other
  machine on the LAN connects fine. To test from the host, add a macvlan shim interface, or
  just test from another device.
- After the switch, Roon remotes may need one manual reconnect ("Find my Roon Core" →
  the new IP).

## Image note

The `debian-12-slim` image lacks `procps`; Roon's wrapper logs `ps: command not found` and
its stale-process handling does not work. Harmless but worth fixing if the image publisher
offers a fuller tag.
