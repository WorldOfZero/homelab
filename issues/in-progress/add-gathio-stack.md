---
title: "Run Gathio for events"
state: in-progress            # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small         # small | medium | large | x-large
tags: [feature, gathio]               # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-15
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: gathio                           # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Run Gathio for events

## Summary

Add a stack for Gathio, so that people can make event pages with RSVPs.

## Acceptance criteria

- [ ] The `events` node joins the tailnet with `tag:container` and `tag:tools`.
- [ ] A person makes an event, and a different person answers it.
- [ ] A dump of MongoDB is in the backups folder.
- [ ] The `gathio` probe succeeds in Prometheus.

## Notes

- 2026-12-15: Tested with the real images: an event, the edit link, a restart, the calendar export, and a dump and restore. Rallly is not added, because it is not free.

## Resolution

<Complete this section when you close the issue.>
