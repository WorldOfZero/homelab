---
title: "Stream games from minerva with Wolf"
state: in-progress
resolution:
priority: medium
effort: medium
tags: [gpu, games]
created: 2026-12-24
closed:
owner: claude
approver:
bookmark: wolf
workspaces: []
metadata: {}
deferred-from:
parent:
depends-on: []
remote:
---


# Stream games from minerva with Wolf

## Summary

Stream games from minerva to Moonlight clients on the tailnet with Wolf: the ROMs of the RomM library through EmulationStation and RetroArch, and PC games through Steam or Lutris. Retire Sunshine.

## Context

[[add-romm-stack]] left out streams from minerva until there was a GPU for them. minerva now has the RTX 2000 Ada ([[use-rtx-2000-ada]]), with NVENC for H.264, HEVC and AV1, and no limit on concurrent sessions.

Wolf, not Sunshine: Wolf is made for a server with no monitor. Each Moonlight client gets its own virtual display and its own app container, so several people can play at once. Sunshine needs a desktop session or a virtual display in its container, and gives one session at a time. The Sunshine stack had no GPU and its image tag no longer existed ([[fix-portainer-image-pulls]]).

## Acceptance criteria

- [x] The Wolf stack is in the repo, on its own tailnet node, with the GPU, and Sunshine is removed. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `grep -q 'games-on-whales/wolf:stable@sha256:' services/wolf/docker-compose.yaml && grep -q 'network_mode: service:tailscale' services/wolf/docker-compose.yaml && ! test -e services/sunshine`
- [x] The README gives the host steps (NVIDIA modeset, the nvidia runtime, uinput and udev), the first deploy, the pairing, and the ROM mounts. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `grep -q 'nvidia_drm/parameters/modeset' services/wolf/README.md && grep -q '85-wolf.rules' services/wolf/README.md && grep -q '/home/retro/ROMs:ro' services/wolf/README.md`
- [x] The stack validates. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `nu scripts/validate.nu --no-tools`
- [ ] After the deploy: a Moonlight client pairs, and plays a ROM of the RomM library in EmulationStation with a gamepad.
- [ ] After the deploy: the Sunshine stack is removed from Portainer, and `/mnt/Fast/Configuration/sunshine` is deleted.

## Out of scope

- Saves shared between RomM in the browser and RetroArch in Wolf.

## Notes

2026-12-24, claude: Decided: Wolf runs in the network of a Tailscale sidecar (`wolf.comet-stork.ts.net`), like the other apps, not with host networking. The sidecars run tailscaled in the kernel (`TS_USERSPACE: false`), so the UDP of a stream does not go through a userspace network stack.
2026-12-24, claude: Decided: the state folder and the socket folder of Wolf are mounted at the same path inside the container as on the host. Wolf finds the host paths of its mounts by its own container, which it finds by the container ID in the mount of `/etc/hostname`; in the network of a sidecar, that is the ID of the sidecar. With the same paths, the paths that Wolf falls back to are right.
2026-12-24, claude: Decided: the NVIDIA container toolkit, not the driver volume that Wolf also documents. The other GPU stacks use the toolkit, and the driver volume must be built again after each driver update, which a TrueNAS update brings. If Docker on minerva has no `nvidia` runtime, each app gets a device request in `config.toml` (README).
2026-12-24, claude: Decided: the image is `stable` pinned by digest. Wolf publishes no version tags: its monthly releases (`v2026.12`) are not semver, so its build makes only `stable`.
2026-12-24, claude: `config.toml` is not in the repo, because Wolf writes paired clients to it. The ROM mounts go into it by hand after the first start.
2026-12-24, claude: Host check on minerva: `docker info` lists the runtimes `runc io.containerd.runc.v2 nvidia`, with `nvidia` as the default runtime, so the app containers of Wolf get the GPU with no device requests in `config.toml`. `nvidia_drm` modeset is `N`: it needs `nvidia-drm.modeset=1` and a reboot. TrueNAS 24.10 (kernel 6.6.44).
2026-12-24, claude: `kernel_extra_options` is set to `nvidia-drm.modeset=1` (it was empty); the reboot is still to come. `/dev/uinput` and `/dev/uhid` exist and are built into the kernel (no module in `lsmod`), so the Post Init script only installs the udev rules.
2026-12-24, claude: After the reboot, `nvidia_drm` modeset is `Y` and `nvidia-smi` shows the RTX 2000 Ada, with Ollama on it. The host steps are done.
2026-12-24, claude: Decided: Wolf has its own tag, `tag:game-streams`, not `tag:games`. It needs the stream ports of Moonlight (TCP and UDP), and the nodes of RomM must not get them. The grant, the Taildash tiles and the tests are in homelab-private (bookmark `samw/wolf-game-streams`).

## Resolution

## Checks
