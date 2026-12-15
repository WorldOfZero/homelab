---
title: "Run golink for tailnet short links"
state: in-progress            # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small         # small | medium | large | x-large
tags: [feature, golink]               # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-14
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: golink-open-webui              # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Run golink for tailnet short links

## Summary

Add a stack for golink, so that people on the tailnet can open services with short links such as `http://go/paste`.

## Context

Run [golink](https://github.com/tailscale/golink) as the stack `services/golink`. It joins the tailnet itself with tsnet as the node `go`, like the stack of [[add-tclip-stack]].

## Acceptance criteria

- [ ] The `go` node joins the tailnet with `tag:container` and `tag:tools`.
- [ ] `http://go/` opens from a device of a member, and a new link works.
- [ ] A link stays available after the container is recreated.
- [ ] The `golink` probe succeeds in Prometheus.
- [ ] Taildash shows the tile in the Tools category.

## Out of scope

- Automatic backups of the links.

## Notes

- 2026-12-14, from the human: add golink. Every tailnet member can use the tools.
- 2026-12-14: The stack uses the image tag `main` with a digest. The tag `latest` is v1.0.0 of January 2025, and it has no `--advertise-tags` option.

## Resolution

<Complete this section when you close the issue.>
