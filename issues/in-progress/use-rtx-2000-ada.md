---
title: "Use the RTX 2000 Ada GPU in the apps of minerva"
state: in-progress
resolution:
priority: medium
effort: small
tags: [gpu]
created: 2026-12-24
closed:
owner: claude
approver:
bookmark: use-rtx-2000-ada
workspaces: []
metadata: {}
deferred-from:
parent:
depends-on: []
remote:
---


# Use the RTX 2000 Ada GPU in the apps of minerva

## Summary

minerva now has an NVIDIA RTX 2000 Ada with 16 GB of memory in place of the T400 with 4 GB. Give the GPU to the apps that can use it, and remove the limits that the 4 GB card needed.

## Context

`nvidia-smi` on minerva on 2026-12-24 shows the NVIDIA RTX 2000 Ada Generation, 16380 MiB, driver 550.127.05, CUDA 12.4. Ada adds AV1 decode and AV1 encode, which the T400 (Turing) did not have. It is a professional card, so the GeForce limit on concurrent NVENC sessions does not apply.

- **Jellyfin** already has the GPU. Its transcoding settings are in the UI, not in the repo: decode AV1, and allow HEVC and AV1 encoding.
- **Immich machine learning** ran on the CPU to keep the 4 GB for Jellyfin and Ollama. It moves to the `-cuda` image, with the GPU.
- **Ollama** kept models loaded for only 5 minutes, one at a time, and kept 1 GB free for Jellyfin.
- **Sunshine** had no GPU, so it could not use NVENC. Wolf replaces it ([[add-wolf-stack]]), with the GPU.
- **Grafana** drew the GPU memory against a fixed 4 GB.

## Acceptance criteria

- [x] Immich machine learning uses the `-cuda` image with the GPU. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `grep -q 'immich-machine-learning:v3.4.2-cuda' services/immich/docker-compose.yaml`
- [x] Ollama keeps models loaded longer, can load two, and keeps 4 GB free for the other apps. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `grep -q 'OLLAMA_MAX_LOADED_MODELS=2' services/ollama/docker-compose.yaml && grep -q 'OLLAMA_GPU_OVERHEAD=4294967296' services/ollama/docker-compose.yaml`
- [x] Game streams have the GPU, for NVENC: Wolf, which replaces Sunshine. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `grep -q 'driver: nvidia' services/wolf/docker-compose.yaml && ! test -e services/sunshine`
- [x] The Jellyfin README gives the transcoding settings for Ada: AV1 decode, and HEVC and AV1 encode. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `grep -q 'NVIDIA RTX 2000 Ada' services/jellyfin/README.md && grep -q 'AV1 encoder' services/jellyfin/README.md`
- [x] The Grafana GPU dashboard reads the total memory from the exporter, and no file still says the GPU is a T400 with 4 GB. [last-run:: 2026-12-24] ✅ 2026-12-24
  check: `grep -q 'nvidia_smi_memory_total_bytes' services/grafana/grafana/provisioning/dashboards/gpu-ollama.json && ! grep -rn 'T400' services --include=*.yaml --include=*.json`
- [ ] After the deploy: the Jellyfin settings are set in the UI, Immich jobs run on the GPU, and a transcode to AV1 works.

## Out of scope

- Larger Ollama models for Tandoor and Open WebUI: [[give-ollama-gpu]] picks the models.

## Notes

2026-12-24, claude: Decided: Ollama keeps 4 GB free (`OLLAMA_GPU_OVERHEAD`) for Jellyfin transcodes (under 1 GB each), Immich machine learning (about 1-2 GB, unloaded after 10 minutes), and Wolf game streams. That leaves Ollama about 12 GB.
2026-12-24, claude: Decided: Jellyfin allows HEVC and AV1 encoding. It picks them only for clients that play them, and falls back to H.264 for the others; AV1 needs less bandwidth for remote streams.

## Resolution

## Checks
