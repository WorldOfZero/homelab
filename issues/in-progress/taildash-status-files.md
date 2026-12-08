---
title: "Serve taildash.json status files for the homelab apps"
state: in-progress     # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: medium         # small | medium | large | x-large
tags: [feature, taildash] # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-08
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: taildash-status # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Serve taildash.json status files for the homelab apps

## Summary

Give the app tiles in taildash a status line and a count, from data that Prometheus already has, with no change to the apps.

## Context

Taildash shows a status line and a count on an app's tile when the app serves `/.well-known/taildash.json` on the same host and port: `{"status": "...", "count": 3}`, status at most 80 characters, count 0 to 9999, 404 when there is nothing to show, under 4 KiB. Most apps here are third-party and cannot serve it, but Prometheus already has their data. A small service, `taildash-status`, builds each file from Prometheus queries, and a Serve route in each Tailscale sidecar sends `/.well-known/taildash.json` to it, so the apps need no change and the file stays on the tailnet.

## Acceptance criteria

- [ ] `taildash-status` serves a file for each app in its config, and 404 when there is nothing to show.
- [ ] The Jellyfin tile shows the streams that play now.
- [ ] Serve on the Jellyfin sidecar sends `/.well-known/taildash.json` to `taildash-status`, and only on the tailnet.
- [ ] The other apps are added after the Jellyfin check.

## Out of scope

- Changes to the apps themselves.

## Notes

- 2026-12-08, from the human: build `taildash-status` and the Serve route on Jellyfin first, check them, then add the others.
- 2026-12-08: `taildash-status` is an inline Python script in the taildash stack, like the Jellyfin exporter, with the apps and their PromQL queries in `taildash-status-apps`. Each status part is left out at 0, and the file is 404 when nothing is left. Checked against the live Prometheus through Grafana: 404 with nothing playing, `{"status": "2 playing", "count": 2}` with a 7-day maximum query, the 80-character and 9999 limits, and 503 when a query fails. It also ran in `python:3.13-alpine3.24` as 65534 with a read-only root and no capabilities.
- 2026-12-08: Serve in tailscale v1.106.4 (`ipn/ipnlocal/serve.go`) strips an exact mount point and sends the path of the Proxy target, so `/.well-known/taildash.json` reaches the backend as `/jellyfin`. Serve also sets `X-Forwarded-Host`. It dials through tailscaled's `SystemDial`; that it resolves `taildash-status` through Docker DNS is not tested.
- 2026-12-08: Deploy check: on a tailnet device, `curl https://jellyfin.comet-stork.ts.net/.well-known/taildash.json` returns 404 when nothing plays, and JSON during a stream. The taildash stack must deploy first, or Serve gets no answer for that path.
- 2026-12-08, from the human: taildash must read movie-night on port 8443. With the plain address it reads port 443 and shows no status. The movie-night deploy README says so. movie-night serves its own file on the host listener, which Serve publishes on 8443 with a `/` route, so it needs no entry in `taildash-status` and no Serve change. The `worldofzero.com/cap/dashboard-app` grant for `tag:movie-night` already sets `"port": 8443`. The guest port 443 goes to 8080, so the file is not on movie-night.worldofzero.com.
- 2026-12-08, from the human (relayed review): the deploy failed because Compose cannot place an inline config in a read-only container. Reproduced with Compose 5.5.0: `cannot create config ... in read-only service ...: \`file\` is the sole supported option`. The earlier test used bind mounts with `docker run`, so it did not catch this. The status service now gets the app list in `APPS_JSON` and the script with `python -c`, both from an `x-taildash-status` block. It started with Compose as 65534 with a read-only root.
- 2026-12-08, from the human: since taildash 0.0.37 per-app settings live only in `dash.yaml`; a `worldofzero.com/cap/dashboard-app` grant sets none. Taildash read the movie-night status file on port 443 until `dash.yaml` set port 8443.
- 2026-12-08, from the human: show recipes in Tandoor, flights in AirTrail, and requests in Seerr, Radarr, Sonarr, Themearr and Bazarr, and books in Kavita. No log scans. For Radarr, Sonarr and Bazarr, requests mean wanted or missing items. For the apps without metrics, use small API exporters.
- 2026-12-08: Radarr, Sonarr and Bazarr use the exportarr metrics. Tandoor, AirTrail, Seerr, Themearr and Kavita each get an `exporter` service with the same inline script, which reads their API with a key from the stack variables, on `:9712`. Prometheus scrapes them every 5 minutes in the `api-exporter` job. APIs were checked in the source: Tandoor `/api/recipe/?page_size=1` `count` (2.7.x, token of the active space); AirTrail v3.11.1 `/api/stats?scope=all` `stats.flights` (completed flights, admin key); Seerr `/api/v1/request/count` `pending` and `processing`; Themearr `/api/stats` and `/api/stats/shows` `pending` with the Settings API key, not the master `THEMEARR_AUTH_TOKEN`; Kavita 0.9.1 `/api/Stats/server/stats` `totalFiles` with `x-api-key` of an admin (cached 10 minutes).

## Resolution

<Complete this section when you close the issue.
- Completed: tell what was done. Link to the changelog version and the decision records, for example `[[0.0.5]]`.
- Abandoned: tell why the work stopped. Link to the issue or decision that replaces it, if one exists.>
