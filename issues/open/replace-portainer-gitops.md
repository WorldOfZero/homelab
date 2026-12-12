---
title: "Keep stack config in Git and deploy without Portainer"
state: open            # open | in-progress | closed. Must match the directory of the file.
resolution:            # completed | abandoned. Set this only when state is closed.
priority: medium       # critical | high | medium | low
effort: large          # small | medium | large | x-large
tags: [infra, deploy]  # Built-in: bug, feature. Add the components the work touches too, for example [bug, scheduler].
created: 2026-12-11
closed:                # YYYY-MM-DD. Set this only when state is closed.
owner:                 # The person or agent working on the issue. Cleared when the issue returns to open.
approver:              # The person or agent who accepts the issue when it closes.
bookmark:              # The jj bookmark of the work on the issue. Set this when work starts.
workspaces: []         # jj workspaces where local work on the issue has happened, for example [fix-login-bug].
metadata: {}           # Optional. Arbitrary key-value notes, for example an AI agent session id to resume work with context: {session-id: "abc123"}.
deferred-from:         # Optional. The issue (as a quoted wikilink) or bookmark that deferred this work.
parent:                # Optional. The parent issue (as a quoted wikilink), if this issue is a sub-issue.
depends-on: []           # Optional. Issues (as quoted wikilinks) that must close before this one can start, for example `["[[faster-startup]]"]`.
remote:                # Optional. A URL: the GitHub issue or Jira ticket that tracks this issue outside the repo.
---

# Keep stack config in Git and deploy without Portainer

## Summary

<One or two sentences. Tell what must change and why.>

## Context

Portainer CE deploys each stack from Git by polling. The config pain from 2026-12:

- About 45 variables in `ENVIRONMENT.md` live only in Portainer forms, entered per stack. `TS_AUTHKEY` is entered in about 20 stacks. Nothing in Git shows which values a stack has, and a missing one (`TANDOOR_SHOPPING_SYNC_TOKEN`) stopped the Tandoor deploys for a month without notice.
- A change to a `ts-serve` config needs a manual **Pull and redeploy**. Inline configs need the `config-content` label hack (see `services/portainer/README.md`).
- Any commit makes every stack pull its images again.
- Each new stack is set up by hand in the Portainer UI.

Candidates:

| Tool | Secrets | Notes |
|---|---|---|
| [doco-cd](https://github.com/kimdre/doco-cd) | SOPS (age) encrypted `.env` files in Git, decrypted at deploy | One small container. Poll or webhook. Config in Git per stack. Closest to this repo's model. |
| [Komodo](https://komo.do) | Shared Variables and Secrets in Komodo, `[[NAME]]` interpolation | Full UI like Portainer. Resource Sync declares stacks in TOML in Git. Heavier (core, periphery, a database). |
| [Arcane](https://getarcane.app) | Per-project `.env` plus a global `.env.global` on the host. Not known whether values from Git can be encrypted. | Portainer-like UI, Go backend, in the TrueNAS apps catalog. GitOps syncs map a repo, branch and compose path to a project, on an interval, and redeploy only when managed content changed. Has a CLI and API. Check the official docs: the sources found were third-party. |
| Own platform | Our choice (SOPS, or a secrets store) | The complicated route. A service that reads the repo and runs `docker compose` per changed stack. It could add what the tools lack: tailnet-identity access (like taildash), per-stack checks of required variables before deploy, Serve config reloads, taildash/Grafana deploy status. Costs: we own its bugs, its security, and its upgrades, and it deploys itself. |
| k3s + Flux or Argo CD | Flux decrypts SOPS natively; Argo CD needs KSOPS, Sealed Secrets or External Secrets | TrueNAS dropped its own k3s in 24.10, so k3s runs in a VM (or a second machine). The Tailscale Kubernetes operator would replace the ~20 sidecars with annotations. Costs: rewrite every stack as manifests, GPU passthrough to the VM for Jellyfin and Ollama, storage over NFS or host paths, host networking for Roon, Sunshine and DLNA, about 1 GB RAM for the control plane, and no HA gain on one node. |
| Docker Swarm + swarm-cd | Swarm secrets, SOPS in swarm-cd | Swarm services cannot use `devices`, which the sidecars (`/dev/net/tun`) and the GPU need. Not viable. |
| Lares (the human's own stack) | None yet: Lares has no config management, so it would need to be added (or Flux on its k3s) | Distributed storage and a k3s cluster. Today it focuses on the distributed storage. Shares the k3s costs above, but its storage could answer the "storage over NFS or host paths" problem. A deploy layer could be built into Lares or run on its cluster. |
| Nomad | Nomad Variables, or Vault | Rejected on 2026-12-11. It has most of the costs of k3s (rewrite every stack as job specs, a new scheduler to run) and a smaller ecosystem, with no Tailscale operator. |
| Stay on Portainer | As now | Cheapest. Does not fix the per-stack variables. |

Recommendation from the 2026-12-11 survey: try doco-cd. A new stack is one folder. Secrets come from a secrets manager, not from Git (see Notes, 2026-12-12). Move one low-risk stack (wallos or audiobookshelf) first, keep Portainer for the rest, then migrate stack by stack. Portainer can stay for viewing containers.

Open questions:
- Which secrets manager: Infisical, OpenBao (or Vault), Bitwarden Secrets Manager or 1Password Connect. It must run without the stacks it serves, or be outside minerva, and the deploy tool must read it (doco-cd lists several external providers).
- Where the secrets manager's own bootstrap credential lives, and its offline copy.
- Whether doco-cd recreates a service when only an inline config changes, and whether it pulls only changed stacks.
- Arcane: can Git-managed env values be encrypted, or must secrets stay in its UI or a host `.env.global`? Does a Git sync recreate a service when only an inline config changes?
- Own platform: which of the gaps above the existing tools cannot close. Build it only for those.
- k3s: worth it only for the Tailscale operator or to learn Kubernetes. Can the GPU move to a VM while host containers still need it?
- Lares: build config management into Lares, or run Flux on its k3s cluster? Can minerva's pools and the GPU take part in the cluster, or does minerva stay a Docker host next to it?
- How the ghcr token for GameScores moves over ([[renew-ghcr-token]]).

## Acceptance criteria

<Each item is one condition that must be true before the issue is complete.>

- [ ] <Condition>

## Out of scope

<List related work that this issue does not include. Create a separate issue for each item that someone must do later.>

## Notes

2026-12-12: From the human: use a secrets manager for the stack secrets, not secrets in the repo (no SOPS or other encrypted files in Git). The repo keeps only the variable names, as `ENVIRONMENT.md` and the compose files do now. The SOPS columns in the table above are kept only for comparison.

2026-12-12: From the human: homelab-private already manages the Tailscale ACLs (tailnet policy, grants, tests) as code. They stay there; this issue does not move them.

2026-12-12: `scripts/portainer-sync.nu` (bookmark `portainer-sync`) creates Portainer stacks from the repo and lists missing variables. It reads values from a local file today; point it at the secrets manager when one is chosen.

## Resolution

<Complete this section when you close the issue.
- Completed: tell what was done. Link to the changelog version and the decision records, for example `[[0.0.5]]`.
- Abandoned: tell why the work stopped. Link to the issue or decision that replaces it, if one exists.>
