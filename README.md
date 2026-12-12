# homelab

A collection of services and configuration. Secrets are managed independently.

Each folder in `services/` is a stack that runs on minerva, deployed by Portainer from this repo.

## Add a service

1. `nu scripts/new-service.nu <name> --image <image>:<version> --port <port> --health <path>` creates `services/<name>/` with the shared Tailscale sidecar (`services/_shared/tailscale.yaml`), a Serve config, the probe labels and a README.
2. Edit the application service, and add each new variable to `ENVIRONMENT.md`.
3. `nu scripts/validate.nu` checks the stack. The `validate` workflow runs it on each pull request.
4. After the push, `nu scripts/portainer-sync.nu create <name>` creates the Portainer stack with Git updates.

Prometheus finds the new sidecar and probe from their labels, so the Grafana stack needs no change.
