---
title: "Run taildash as the tailnet homepage"
state: in-progress     # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small          # small | medium | large | x-large
tags: [feature, taildash] # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-07
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: taildash-stack # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Run taildash as the tailnet homepage

## Summary

Add a stack for taildash, a homepage built from the devices on the tailnet, in the form of the other homelab stacks.

## Context

Run [WorldOfZero/taildash](https://github.com/WorldOfZero/taildash) as the stack `services/taildash`. Taildash builds a homelab homepage from the tailnet. It joins the tailnet itself with tsnet, so it has no Tailscale sidecar. It reads a Tailscale OAuth client (id and secret) as Docker secrets, and its page config from `dash.yaml`.

## Acceptance criteria

- [ ] `services/taildash/docker-compose.yaml` runs taildash from a pinned image version, with `dash.yaml` inline as a Compose config, and its state and OAuth secrets under `/mnt/Fast/Configuration/taildash`.
- [ ] A tailnet policy grant gives `worldofzero.com/cap/dashboard` to the people who may open the page.
- [ ] The taildash node joins the tailnet as `dash` with `tag:dashboard`, and its page loads on the tailnet.
- [ ] The state folder and the secret files are owned by 65532, the user of the image.
- [ ] The tailnet policy grants `tag:dashboard` access to the app nodes on tcp:443 and tcp:8443.
- [ ] movie-night has a tile and shows as serving, with its port from a `worldofzero.com/cap/dashboard-app` policy grant.
- [ ] The OAuth client has only the scopes that taildash needs.

## Out of scope

- Replacing the Homepage stack (`services/homepage`).

## Notes

- 2026-12-07, from the human: a sample compose file from the taildash repo, with the config and secrets under `/opt/taildash` and the state in a named volume.
- 2026-12-07: The stack moves those paths to `/mnt/Fast/Configuration/taildash`, like the other stacks, and pins the image with `TAILDASH_VERSION`, like movie-night. The taildash repo is private and could not be read from the sandbox, so these are not verified: the tag of the node, the port that taildash serves, a health check command, and the OAuth scopes that it needs.
- 2026-12-07, from the human: pass `dash.yaml` in from the compose file as a config. The stack now holds it inline, so it is in git and changes on redeploy, not by live reload. It sets the node hostname `dash`, the application capability `worldofzero.com/cap/dashboard`, and discovery of devices with `tag:container`. In the compose files, only the `tailscale` stack advertises `tag:container`. Other sidecars show only if the admin console gives them that tag.
- 2026-12-07, from the taildash implementer (relayed by the human): `dash.yaml` parses with the taildash config loader. The image runs as 65532, and a bind mount keeps the host owner, so the state dataset and the secret files must belong to 65532 or the first start fails. movie-night needs `port: 8443` in the config, which needs taildash 0.0.34. `exclude: [dash]` is not needed: taildash skips its own node, which has `tag:dashboard`. `TZ` does nothing, because the image logs in UTC. Inline `configs:` content needs Compose v2.23.1 or later. The movie-night and tsidp stacks already deploy with inline configs through Portainer, so the Portainer Compose is new enough.
- 2026-12-07: The stack now sets `user: "65532:65532"` and documents the ownership in its header, adds the movie-night port, and drops `exclude` and `TZ`. The served port is 443 on the tailnet. The health check is still unknown.
- 2026-12-07, from the taildash implementer (relayed by the human): taildash 0.0.36 reads per-app settings (port, category, name, description, icon, pin, hide, path) from the tailnet policy, through the capability `worldofzero.com/cap/dashboard-app` granted from an app's tag to `tag:dashboard`. A policy change applies within a minute, with no redeploy. `dash.yaml` needs no `services:` block. Apps with no category take one from the apps that share a tag.
- 2026-12-07: The stack drops the `services:` block, so it needs taildash 0.0.36 or later, and the movie-night port 8443 must come from a policy grant. The service now has the `config-content` label from `services/portainer/README.md`, so a GitOps update applies a change to `dash.yaml`.
- 2026-12-19: The image is pinned in the compose file, `ghcr.io/worldofzero/taildash:0.0.80`, in place of `TAILDASH_VERSION`. The Renovate group `taildash` updates it with the Taildash search providers in one pull request.
- 2026-12-19: From the human: taildash replaces Homepage fully. The Homepage stack (`services/homepage`) is removed from the repo.

## Resolution

<Complete this section when you close the issue.
- Completed: tell what was done. Link to the changelog version and the decision records, for example `[[0.0.5]]`.
- Abandoned: tell why the work stopped. Link to the issue or decision that replaces it, if one exists.>
