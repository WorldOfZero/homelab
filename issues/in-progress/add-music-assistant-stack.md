---
title: "Add a Music Assistant stack for multi-room audio from Jellyfin"
state: in-progress     # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: medium         # small | medium | large | x-large
tags: [feature, music-assistant, jellyfin, roon] # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-22
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner: claude          # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark: music-assistant # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: [music-assistant] # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Add a Music Assistant stack for multi-room audio from Jellyfin

## Summary

Run Music Assistant on minerva, with Jellyfin as its music source. Use it to test grouped playback on the Bluesound devices and the Sennheiser AMBEO Soundbar Max.

## Context

The human wants multi-room playback of the Jellyfin music on all the speakers of the home, also on devices that are not Roon Ready. The Bluesound devices use BluOS and AirPlay 2. The AMBEO Soundbar Max (with its subwoofer) uses AirPlay 2 and Chromecast, and is not a BluOS device. Only AirPlay 2 keeps a group of these two brands in sync, at 16-bit/44.1 kHz. A group of only Bluesound devices can use BluOS at full resolution.

Music Assistant already supports Jellyfin as a source, and BluOS, AirPlay and Google Cast as players. This test shows if a custom bridge for Jellyfin is necessary.

Discovery and streaming need the LAN at layer 2. Host networking caused Roon to crash on minerva (see [[diagnose-roon-disconnects]]). Docker allows only one macvlan network on `eno1`, so the stack joins the `roon-lan` macvlan network of the Roon stack as an external network. Jellyfin is only on the tailnet, so the stack uses the shared Tailscale sidecar.

## Acceptance criteria

- [ ] `services/music-assistant` has a stack with the Tailscale sidecar on `roon-lan` at `192.168.1.214`.
- [ ] `nu scripts/validate.nu` passes.
- [ ] The README tells how to deploy the stack and configure the providers.
- [ ] After the deploy, Music Assistant finds the Bluesound devices and the soundbar, and plays music from Jellyfin.
- [ ] The human reports the sync and the audio quality of a group with the soundbar and a Bluesound device.

## Out of scope

- A custom bridge that shows Music Assistant groups as play targets in the Jellyfin apps.
- Changes to the Roon stack.

## Notes

2026-12-22: From the human: use the `roon-lan` network and the address `192.168.1.214`. The stack must not interfere with the Roon deployment.

## Resolution

