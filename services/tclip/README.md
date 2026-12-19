# tclip

[tclip](https://github.com/tailscale-dev/tclip) is a pastebin for the tailnet. It runs at `https://paste.comet-stork.ts.net`.

Each person who can reach the node can list and read all pastes. Do not paste secrets.

## First deploy

1. In the TrueNAS UI, create the dataset `/mnt/Fast/Configuration/tclip`. Set its owner to `65532:65532`. Do not create it with `zfs create`.
2. Make sure that MagicDNS and HTTPS certificates are on in the Tailscale admin console, and that no other node has the name `paste`.
3. Make sure that `TS_AUTHKEY` is in the values file of `scripts/portainer-sync.nu`. The key must not be ephemeral, because an ephemeral node goes away when the container stops.
4. Create the stack: `nu scripts/portainer-sync.nu create tclip`.
5. Make sure that the tailnet policy lets people, and the Grafana node for its probe, reach the `paste` node on tcp:443.
6. Make sure that the `paste` node has `tag:container` and `tag:tools`, or taildash does not show it. Taildash finds nodes by `tag:container`, and the tailnet policy shows the tiles of `tag:tools` to every member. tclip cannot ask for a tag itself. The node gets the tags of its auth key. If the key does not have both tags, add them in the admin console: Machines, then `paste`, then Edit ACL tags.
7. Make sure that the tailnet policy lets `tag:dashboard` reach the `paste` node on tcp:443.

Prometheus finds the probe from the labels in `docker-compose.yaml`, so Grafana needs no change.

## Paste from a terminal

Use the `tclip` command:

```bash
go install github.com/tailscale-dev/tclip/cmd/tclip@latest
dmesg | tclip -target https://paste.comet-stork.ts.net -n dmesg.txt
```

Or use curl:

```bash
curl -H 'Accept: text/plain' --data-urlencode 'filename=notes.txt' --data-urlencode 'content@notes.txt' https://paste.comet-stork.ts.net/api/post
```

Both commands print the URL of the paste.

## Taildash search

The service `taildash-search` lets the Taildash search box find pastes by file name and text. It is its own tailnet node, `paste-search`, with `tag:provides-search` and `tag:tools`. Every member can read every paste, so no member connects an account. It searches the 100 newest pastes.

1. Make the state folder: `sudo install -d -o 65532 -g 65532 -m 700 /mnt/Fast/Configuration/tclip-search`.
2. Set `TAILDASH_SEARCH_AUTHKEY` to an auth key with `tag:provides-search` and `tag:tools`, and deploy. Remove the variable after the first start.
