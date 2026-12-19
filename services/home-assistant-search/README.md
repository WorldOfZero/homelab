# Home Assistant search

The Taildash search provider of Home Assistant. It lets the Taildash search box find the devices, automations, scripts and scenes of Home Assistant, with the account of each viewer. Home Assistant runs on the Home Assistant Yellow (see `services/home-assistant`), so this provider is a stack of its own on this host. It is its own tailnet node, `homeassistant-search`, with `tag:provides-search` and `tag:home-assistant`, and it reaches Home Assistant over the tailnet.

## First deploy

1. Merge the tailnet policy in homelab-private that lets `tag:provides-search` reach `tag:home-assistant`.
2. Make the state folder, owned by the image user: `sudo install -d -o 65532 -g 65532 -m 700 /mnt/Fast/Configuration/home-assistant-search`.
3. Make an auth key with the tags `tag:provides-search` and `tag:home-assistant`. Set it as `TAILDASH_SEARCH_AUTHKEY` in the values file of `scripts/portainer-sync.nu`, under `home-assistant-search`.
4. Create the stack: `nu scripts/portainer-sync.nu create home-assistant-search`. Remove the auth key after the first start.

## Use

Each viewer connects their own Home Assistant account the first time they search: the results show "Connect your Home Assistant account". The viewer makes a long-lived access token in their Home Assistant profile (Security) and pastes it. The state folder holds the token of each viewer.

The token has all the rights of its user: Home Assistant has no read-only token. Home Assistant has no permissions for each device, so each viewer finds all devices, and also automations, scripts and scenes. A result opens the entity in Home Assistant; for an admin, an automation, script or scene opens its editor.
