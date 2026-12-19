# Open WebUI

[Open WebUI](https://github.com/open-webui/open-webui) is a chat page for the models of the `ollama` stack. It runs at `https://chat.comet-stork.ts.net`.

Each tailnet member can log in and use each model. The chats of a member are private, but an admin can read them.

## First deploy

1. Merge the tailnet policy that has `tag:tools` (homelab-private). Before that, the node cannot ask for the tag and does not join.
2. In the TrueNAS UI, create these datasets or folders. Do not create them with `zfs create`.
   - `/mnt/Fast/Configuration/open-webui`
   - `/mnt/Fast/Configuration/tailscale/state-open-webui`
3. In the tsidp UI (`https://idp.comet-stork.ts.net`), create a client with the redirect URI `https://chat.comet-stork.ts.net/oauth/oidc/login/callback`.
4. Put these values in the `open-webui` section of the values file of `scripts/portainer-sync.nu`:
   - `OPEN_WEBUI_OIDC_CLIENT_ID` and `OPEN_WEBUI_OIDC_CLIENT_SECRET`, from the tsidp client.
   - `OPEN_WEBUI_SECRET_KEY`, from `openssl rand -hex 32`. If you change it later, each user must log in again.
5. Create the stack: `nu scripts/portainer-sync.nu create open-webui`. The image is about 5 GB.
6. Log in immediately with "Continue with Tailscale". **The first account becomes the admin.**
7. Make sure that the `chat` node has `tag:container` and `tag:tools` in the admin console. Without them, taildash does not show it.

Prometheus finds the sidecar and the probe from the labels in `docker-compose.yaml`, so Grafana needs no change.

## Log in when tsidp is down

Accounts from tsidp have a random password. To keep a way in, set a password for the admin in **Admin Panel > Users**. Then the login form accepts the email and that password.

## Settings

Open WebUI saves most settings in its database at the first start. After that, change them in **Admin Panel > Settings**, because a change to the environment variable does nothing. The login settings (`OAUTH_*`) always come from the compose file.

Models run on the `ollama` stack, which keeps one model in memory. Two members who use different models wait for each other.

## Taildash search

The service `taildash-search` lets the Taildash search box find each member's own old chats, and adds a "Chat about" row that opens a new chat with the search. It is its own tailnet node, `chat-search`, with `tag:provides-search` and `tag:tools`.

1. In **Admin Panel > Settings > General**, turn on **API Keys**. In **Admin Panel > Users > Groups > Default permissions**, turn on the feature **API Keys** for members.
2. Make the state folder: `sudo install -d -o 65532 -g 65532 -m 700 /mnt/Fast/Configuration/open-webui-search`.
3. Set `TAILDASH_SEARCH_AUTHKEY` to an auth key with `tag:provides-search` and `tag:tools`, and deploy. Remove the variable after the first start.

Each member connects once from the search results, with an API key from **Settings > Account**. Open WebUI has one key for each user, so a new key stops the old one.
