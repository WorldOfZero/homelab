# Portainer

Portainer deploys the stacks in this repo from Git. It runs on minerva as the TrueNAS app `ix-portainer`, not as a stack from this repo, so this folder has no compose file.

## Automatic Git updates

Turn on automatic updates once for each stack. Then a push to `main` reaches minerva without a redeploy in Portainer.

In the stack, select **Editor**, then turn on **GitOps updates**:

- Mechanism: **Polling**
- Fetch interval: `5m`
- Force redeployment: off. If it is on, each poll deploys again, and each poll rebuilds the `build:` services.

The menu names can change between Portainer versions. These results are from a test on Portainer CE 2.45.1:

| Change in Git | Result of the Git update |
|---|---|
| Image, command or other service setting | Portainer recreates only that service |
| Inline `configs` content, with the label below | Portainer recreates only that service |
| Inline `configs` content, without the label | No change to the container, and the old config stays |
| Any commit, for a service with `build:` | Portainer builds the image again and recreates the service |
| A file that no service uses | Other services do not restart |

A commit anywhere in the repo starts an update of all stacks that use automatic updates. Each update also pulls all images, so a service with a mutable tag such as `:latest` can change after an unrelated commit. Pin the tag of a service that must not change.

## Inline configs

Compose does not recreate a container when only the content of a config changes. **Pull and redeploy** in the Portainer UI recreates all containers of the stack, but a Git update does not.

To make a Git update apply a config, put the content in a label of the service that uses it:

```yaml
configs:
  my-exporter:
    content: &my-exporter |
      print("my exporter")

services:
  exporter:
    labels:
      config-content: *my-exporter
    configs:
      - source: my-exporter
        target: /exporter.py
```

The label changes the service when the config changes. The content is visible in `docker inspect`, like an environment variable. cAdvisor does not export this label, because `-store_container_labels=false` is set.

The `ts-serve` configs do not have the label. A change to one recreates nothing, so use **Pull and redeploy** for that stack. With a label, the sidecar and all services that share its network would restart when the label is first added.

## Create stacks from the repo

`scripts/portainer-sync.nu` creates a stack for a folder in `services/` through the Portainer API, with the Git settings above: this repo, `main`, the folder's `docker-compose.yaml`, and automatic updates every 5 minutes. It also shows which stacks lack a variable that their compose file needs.

1. In Portainer, create an access token (**My account > Access tokens**).
2. Put the stack variables in `~/.config/homelab/stack-env.yaml`, outside the repo. Values under `shared` go to every stack that uses them:

   ```yaml
   shared:
     TS_AUTHKEY: tskey-...
   stacks:
     immich:
       IMMICH_DB_PASSWORD: ...
     arr/radarr:
       RADARR_APIKEY: ...
   ```

   To edit the values of one stack, use `config edit`. It opens `$VISUAL`, `$EDITOR` or `vi` with only the section of that stack, and adds a line for each required variable that has no value. It needs no Portainer token. A graphical editor must wait until you close the file, for example `EDITOR="code --wait"`. To send new values to an existing stack, use `redeploy`.

3. Run it with Nushell:

   ```nu
   $env.PORTAINER_URL = "https://<portainer address>"
   $env.PORTAINER_TOKEN = "<token>"
   nu scripts/portainer-sync.nu plan              # each stack: in Portainer, Git updates, missing variables
   nu scripts/portainer-sync.nu config edit immich  # edit the values of this stack in your editor
   nu scripts/portainer-sync.nu create immich     # shows the stack, asks before it creates it, and waits until it runs
   nu scripts/portainer-sync.nu redeploy immich   # deploys an existing stack with the values file, and waits until it runs
   ```

   A new node can need your approval in Tailscale. `create` and `redeploy` then show the name of the node and a link to the admin console. Approve the node there, and the script continues. If Compose stopped before the approval (after about 3 minutes), the script deploys the stack again.

   `redeploy` sends all variables of the stack. A value in the values file replaces the value in Portainer, and a variable that only Portainer has stays. Portainer 2.40 deletes all variables of a stack on a deploy that sends none.

   You can stop the wait with Ctrl-C, because Portainer continues the deploy. If you approve the node later, run `redeploy` to start the rest of the stack.

The script finds an existing stack by its compose file path, so the stack names in Portainer do not have to match. Only `redeploy` changes an existing stack, and it keeps the variables that Portainer has. `plan` checks the variables of an existing stack against what Portainer has, and of a new stack against the values file. A variable counts as missing when the compose file uses it with no default, as `${X}`, `${X:?...}` or `$X`.

The values file holds secrets in plain text. Keep it out of the repo and readable only by you.

## GitHub token for image pulls

Portainer uses a GitHub token to pull images from `ghcr.io`, and the GameScores image needs it. The token expires after 90 days. The current token expires about 2027-01-31. The issue `renew-ghcr-token` tracks this date.

When the token expires, all `ghcr.io` pulls fail, also for public images. Each Git update of a stack with such an image stops, and the stack keeps its old containers. The Portainer logs show `denied: denied`, and the running containers continue to work.

To renew the token:

1. In GitHub, create a token with the `read:packages` permission.
2. In Portainer, update the `ghcr.io` entry in **Registries**. If you logged in on the host, run `sudo docker login ghcr.io` instead.
3. Do not put the token in this repo.
4. Check that the Portainer logs show no new `denied` lines after the next poll.
5. Change the date in this section and in the issue.
