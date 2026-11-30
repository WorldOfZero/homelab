---
title: "Scrape the disc ripper and add its dashboard"
state: in-progress     # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small          # small | medium | large | x-large
tags: [feature, grafana, disc-ripper] # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-11-30
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: disc-ripper-dashboard # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: [fable]    # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Scrape the disc ripper and add its dashboard

## Summary

Scrape the Prometheus metrics of the disc ripper, and add a "Disc Ripper" dashboard. The ripper runs on hestia, the Windows PC on the tailnet, not on minerva.

## Context

The status page of the ripper is on port 8095 of hestia. It serves `GET /metrics` in the Prometheus text format, with no authentication. All metrics have the prefix `discripper_`.

The dashboard comes from `projects/disc-ripper/grafana/disc-ripper.json` in the Crafts repo. Its uid is `disc-ripper`, and it has the tags `homelab` and `apps`. Each query filters on `job="disc-ripper"`, so the scrape job must have exactly this name.

Facts about the metrics:

- The totals for each drive (`discripper_drive_discs`, `_read_errors`, `_ripped_bytes`, `_rip_seconds`) are gauges. They come from the history of the last 200 discs of each drive, so they can go down. Use `clamp_min(delta(...), 0)`, not `rate()` or `increase()`.
- The `drive` label is the MakeMKV name, with the firmware and the serial number. A firmware flash starts a new series. Group by `letter` (for example `E:`), because it does not change.
- `discripper_drive_health` is 0 for healthy, 1 for watch, and 2 for problem.

hestia has a known network problem, so some scrapes can fail. It has packet loss, which also causes Roon connection failures.

## Acceptance criteria

- [x] Prometheus has a `disc-ripper` scrape job for hestia port 8095.
- [x] The dashboard file is in `services/grafana/grafana/provisioning/dashboards/disc-ripper.json`.
- [x] The Grafana README lists the dashboard and the network exposure of the status page.
- [x] The `disc-ripper` target is up in Prometheus after the deploy.
- [ ] The dashboard loads in the Homelab folder.
- [ ] The "Active rips" panel shows a bar while a disc rips.
- [ ] The "Discs" table shows each disc of the drive history, with its title and outcome.

## Out of scope

- An alert for `discripper_drive_health == 2`, or for `up{job="disc-ripper"} == 0` for 10 minutes.

## Notes

- 2026-11-30: From the human: the ripper PC is `hestia`.
- 2026-11-30: The scrape target is the tailnet IP `100.97.182.39:8095`, with the label `instance: hestia`. The Prometheus container is on Docker bridge networks. The minerva host has `tailscale0`, so the container can probably route to tailnet IPs through the host. No current target uses a MagicDNS name from Prometheus, and it is not known if the Docker DNS on minerva can resolve these names. The blackbox exporter resolves them only because it uses the network of the Grafana sidecar. The IP comes from the Karakeep and Roon logs.
- 2026-11-30: The sandbox can not connect to hestia (the proxy blocks it) or to minerva Docker. Thus the path is not tested. After the deploy, run `docker exec <prometheus container> wget -qO- http://100.97.182.39:8095/metrics | head` on minerva. Also check that the tailnet policy lets minerva connect to hestia on port 8095.
- 2026-11-30: The sandbox can not read the Crafts repo, because it has no GitHub token for it. The dashboard file is not copied yet.
- 2026-11-30: After the deploy, `up{job="disc-ripper", instance="hestia"}` is 1. Thus the tailnet IP target works from the Prometheus container.
- 2026-11-30: The human gave a script that makes the dashboard, but the terminal cut three panel descriptions. The dashboard comes from this script, with new text for these descriptions: Version, Needs review and Active rips. Thus the file is not the same as the file in the Crafts repo.
- 2026-11-30: All 22 queries of the dashboard run on the live Prometheus with no errors. A rip in drive E: shows in the "Active rips" query. The panels that use `delta()` show 0 until Prometheus has 1 hour or 1 day of data.

- 2026-11-30: From the human: disc ripper 0.0.44 adds `discripper_disc_finished_timestamp_seconds`, `_ripped_bytes`, `_read_errors` and `_rip_seconds`, with one series for each disc try. The labels are `letter`, `job_id`, `label`, `title`, `format` and `outcome`. `title` is empty unless the outcome is `filed`. The history keeps at most 200 discs for each drive.
- 2026-11-30: Added the "Disc history" row with the "Discs" table, newest first. The ripper updates to 0.0.44 after the rip in drive E: ends. Before that, the table has no data.

- 2026-11-30: Disc ripper 0.0.44 is live. The history has 123 disc tries, each with a unique `job_id`, and the four disc metrics have the same series. Prometheus drops a label with an empty value, so `title` and `format` are absent on some series. The table shows "–" for an empty or absent value.
- 2026-11-30: From the human: disc ripper 0.0.45 separates the rip phase from the copy phase. "Rip speed" now uses `discripper_job_rip_speed_bytes`, and a new "Copy speed" panel uses `discripper_job_copy_speed_bytes`. With verifyCopy, the copy speed counts each file two times. The Drives table has an Activity column from `discripper_drive_activity`. In 0.0.45, the values of `discripper_drive_ripped_bytes`, `discripper_drive_speed_x` and `discripper_disc_ripped_bytes` go down to half one time, because a bug doubled the old values.

## Resolution

<Complete this section when you close the issue.>
