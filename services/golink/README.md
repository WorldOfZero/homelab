# golink

[golink](https://github.com/tailscale/golink) gives the tailnet short links. `http://go/paste` can open the paste tool, for example. It runs at `https://go.comet-stork.ts.net`.

Each tailnet member can make links. Only the owner of a link can change it.

## First deploy

1. Merge the tailnet policy that has `tag:tools` (homelab-private). Before that, the node cannot ask for the tag and does not join.
2. In the TrueNAS UI, create the dataset `/mnt/Fast/Configuration/golink`. Set its owner to `65532:65532`. Do not create it with `zfs create`.
3. Make sure that MagicDNS and HTTPS certificates are on in the Tailscale admin console, and that no other node has the name `go`.
4. Make sure that `TS_AUTHKEY` is in the values file of `scripts/portainer-sync.nu`. The key must not be ephemeral, because an ephemeral node goes away when the container stops. If the key has tags, they must permit `tag:container` and `tag:tools`.
5. Create the stack: `nu scripts/portainer-sync.nu create golink`.
6. Make sure that the `go` node has `tag:container` and `tag:tools` in the admin console. Without them, taildash does not show it.

Prometheus finds the probe from the labels in `docker-compose.yaml`, so Grafana needs no change.

## Use

- Open `http://go/` to make a link. The first visit in a browser can need the `http://`, or the browser searches for "go".
- Open `http://go/.all` to see all links.
- Firefox: in `about:config`, set `browser.fixup.domainwhitelist.go` to `true`.

## Back up the links

```bash
curl -L http://go/.export > links.json
```
