---
title: "Run RomM as the ROM library"
state: in-progress            # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: small         # small | medium | large | x-large
tags: [feature, romm]               # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-14
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: romm                           # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Run RomM as the ROM library

## Summary

Add a stack for RomM, so that people can browse and play the ROMs on Vault in the browser.

## Context

Run [RomM](https://github.com/rommapp/romm) as the stack `services/romm`, with the shared sidecar as the node `romm`. Users log in through tsidp, as in [[enable-tsidp-more-services]]. It reads the same folder as the Moonfin library of Jellyfin. See [[stop-jellyfin-scanning-game-disc-images]].

## Acceptance criteria

- [ ] The `romm` node joins the tailnet with `tag:container` and `tag:games`.
- [ ] A user logs in through tsidp, and the admin from the setup wizard can make that user an admin.
- [ ] A scan finds the platforms in `/mnt/Vault/Media/Games`.
- [ ] A game plays in the browser, and its save stays after the container is recreated.
- [ ] A second admin with a password exists, as a way in when tsidp is down.
- [ ] A GameCube game plays through `romm-streaming`, if the driver on minerva is 580 or newer.
- [ ] The `romm` probe succeeds in Prometheus.
- [ ] Taildash shows the tile in the Games category.

## Out of scope

- Streams of PC games, with Wolf or Sunshine. `services/romm-streaming` streams console games.

## Notes

- 2026-12-14, from the human: stream ROMs from different game platforms, and console games from itch.io. Add RomM for now.
- 2026-12-14: Tested with the real image and a mock of tsidp. The roles, a scan, a download and the read-only library work. Play in the browser is not tested.
- 2026-12-14, from the human: add the streaming add-on of RomM. The stack `services/romm-streaming` is separate, so a problem with the GPU does not stop RomM. Tested with RomM and the broker from source: the path through the sidecar, the secret, the platforms and the isolation. The emulators and the GPU are not tested. The last known driver on minerva is 550 (2026-10-11), and the container needs 580.

## Resolution

<Complete this section when you close the issue.>
