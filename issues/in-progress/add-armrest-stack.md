---
title: "Add the Armrest stack for the media room remote"
state: in-progress
resolution:
priority: medium
effort: small
tags: [media]
created: 2026-12-27
closed:
owner: claude
approver:
bookmark: samw/ai/armrest
workspaces: []
metadata: {}
deferred-from:
parent:
depends-on: []
remote:
---

# Add the Armrest stack for the media room remote

## Summary

Run Armrest, the remote of the media room, on minerva. Phones on the tailnet and guests on the LAN must reach it at
`https://armrest.comet-stork.ts.net` with a valid certificate.

## Context

Armrest is a Go server and a web app (github.com/WorldOfZero/armrest). It drives Home Assistant, the Shield and the
Roon Core. It must be on the LAN for guests and for Roon, so it joins the `roon-lan` macvlan network, as Music
Assistant does ([[services/music-assistant/README#Networks]]). Serve answers only on the tailnet, so Armrest serves
HTTPS itself with the certificate that it gets from the sidecar ([[services/armrest/README#Networks and HTTPS]]).

## Acceptance criteria

- [x] `nu scripts/validate.nu` passes. [last-run:: 2026-12-27] ✅ 2026-12-27
  check: `nu scripts/validate.nu`
- [ ] The stack runs on minerva, and the probe of `https://armrest.comet-stork.ts.net/healthz` is up.
- [ ] A phone that is not on the tailnet opens `https://armrest.comet-stork.ts.net/` on the LAN with no certificate warning.
- [ ] The tailnet policy lets `tag:media` reach Home Assistant.

## Out of scope

- The tests of each device: they are issues of the Armrest repo.

## Notes

- The image `ghcr.io/worldofzero/armrest:0.1.0` exists only after the first push to `main` of the Armrest repo.
- 2026-12-27: Set the entity ids from the `entities` command against the real Home Assistant (see [[services/armrest/README#The setup]]). The Xbox and the projector are not in the setup yet.
- The Shield uses the Home Assistant adapter until the Armrest spike of the Shield chooses the direct path.

2026-12-27: Deployed. The server got the certificate from the sidecar and connected to Home Assistant. The first deploy left /config/setup.yaml missing (see the README); a remove and redeploy fixed it.

## Resolution
