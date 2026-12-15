---
title: "Run tclip as the tailnet pastebin"
state: in-progress            # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small         # small | medium | large | x-large
tags: [feature, tclip]               # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-14
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark:              # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Run tclip as the tailnet pastebin

## Summary

Add a stack for tclip, so that people on the tailnet can share text and code.

## Context

Run [tclip](https://github.com/tailscale-dev/tclip) as the stack `services/tclip`. It joins the tailnet itself with tsnet as the node `paste`, so it has no Tailscale sidecar, like the stack of [[add-taildash-stack]].

## Acceptance criteria

- [ ] The `paste` node joins the tailnet, and `https://paste.comet-stork.ts.net` loads.
- [ ] A paste stays available after the container is recreated.
- [ ] The `paste` probe succeeds in Prometheus.
- [ ] The `paste` node has `tag:container`, and taildash shows its tile.

## Out of scope

- Public pastes through Tailscale Funnel.

## Notes

- 2026-12-14, from the human: add the Tailscale tclip paste tool to the homelab.
- 2026-12-14: tclip publishes only the tag `latest`, so the stack pins the digest. The image was not pulled or started, because the sandbox could not reach ghcr.io. These are not verified: the start as the user 65532, and the probe.
- 2026-12-14, from the human: the stack does not make the app visible in taildash. Taildash lists only nodes with `tag:container`. tclip has no setting for tags, so the tag must come from the auth key or the admin console. The README now has this step.
- 2026-12-14, from the human: taildash replaces Homepage, so tclip gets no Homepage link.

## Resolution

<Complete this section when you close the issue.>
