---
title: "Run AdventureLog with flights from AirTrail"
state: in-progress            # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small         # small | medium | large | x-large
tags: [feature, adventurelog]               # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-15
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: adventurelog                           # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Run AdventureLog with flights from AirTrail

## Summary

Add a stack for AdventureLog, update AirTrail, and copy flights from AirTrail to AdventureLog.

## Context

The services must share data, so that people do not type it twice. AdventureLog has no AirTrail integration, so the stack has its own sync script. It has an Immich integration.

## Acceptance criteria

- [ ] AirTrail 3.15.1 has the flights from before the update, and the `airtrail_flights_completed` metric continues.
- [ ] The `trips` node joins the tailnet with `tag:container` and `tag:flights`.
- [ ] A user logs in through tsidp.
- [ ] A flight in AirTrail shows in the correct trip in AdventureLog.
- [ ] A photo from Immich shows at a place.
- [ ] The `adventurelog` probe succeeds in Prometheus.

## Notes

- 2026-12-15: Tested with the real images and a mock of tsidp: the AirTrail update from 3.11.1 with an old API key, the login, and the sync (create, change, delete, a bad key, AirTrail down). The download of the countries and Immich are not tested.

## Resolution

<Complete this section when you close the issue.>
