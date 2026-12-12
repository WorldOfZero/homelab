# Create a new stack folder in services/, with the shared Tailscale sidecar, a Serve config, the
# Prometheus probe labels and a README with the steps to deploy it.
#
#   nu scripts/new-service.nu photos --image ghcr.io/example/photos:1.2.3 --port 8080 --health /api/health
#
# Then edit the application service (volumes, environment), and run nu scripts/validate.nu.

const TAILNET = "comet-stork.ts.net"

def repo-root [] { $env.FILE_PWD | path dirname }

def main [
    name: string            # stack folder and tailnet name, for example photos or arr/prowlarr
    --image: string         # application image with a version tag, for example ghcr.io/example/photos:1.2.3
    --port: int = 80        # the port the application listens on in its container
    --health: string = "/"  # path that the blackbox probe requests, for example /api/health
] {
    if ($image | is-empty) { error make {msg: "Give --image with a version tag."} }
    let tag = ($image | split row "/" | last)
    if not ($tag | str contains ":") or ($tag | str ends-with ":latest") {
        error make {msg: $"($image) has no version tag. Pin a version, for example ($image):1.2.3."}
    }
    let host = ($name | path basename)
    if not ($host =~ '^[a-z][a-z0-9-]*$') { error make {msg: "The name must be lowercase letters, digits and dashes."} }
    let dir = ((repo-root) | path join "services" $name)
    if ($dir | path exists) { error make {msg: $"services/($name) exists already."} }
    let depth = ($name | split row "/" | length)
    let shared = ((1..$depth | each { ".." } | str join "/") + "/_shared")
    let health_path = (if ($health | str starts-with "/") { $health } else { "/" + $health })

    let compose = $'configs:
  ts-serve:
    content: |
      {"TCP":{"443":{"HTTPS":true}},
      "Web":{"$${TS_CERT_DOMAIN}:443":
          {"Handlers":{"/":
          {"Proxy":"http://127.0.0.1:($port)"}}}},
      "AllowFunnel":{"$${TS_CERT_DOMAIN}:443":false}}

services:
  tailscale:
    extends:
      file: ($shared)/tailscale.yaml
      service: tailscale
    container_name: tailscale-($host)
    hostname: ($host)
    labels:
      homelab.probe.url: https://($host).($TAILNET)($health_path)
      homelab.probe.app: ($host)
    volumes:
      - /mnt/Fast/Configuration/tailscale/state-($host):/var/lib/tailscale

  application:
    image: ($image)
    network_mode: service:tailscale
    container_name: app-($host)
    environment:
      TZ: America/Los_Angeles
    volumes:
      - /mnt/Fast/Configuration/($host):/config
    depends_on:
      tailscale:
        condition: service_healthy
    restart: always

networks:
  tailnet-local:
    external: true # Create once on the host: docker network create tailnet-local
'
    let title = ($host | split row "-" | each {|w| $w | str capitalize } | str join " ")
    let readme = $'# ($title)

($title) runs at `https://($host).($TAILNET)`.

## First deploy

1. In the TrueNAS UI, create these datasets or folders. Do not create them with `zfs create`.
   - `/mnt/Fast/Configuration/($host)`
   - `/mnt/Fast/Configuration/tailscale/state-($host)`
2. Add each new variable of the compose file to `ENVIRONMENT.md`, and its value to the values file of `scripts/portainer-sync.nu`.
3. Create the stack: `nu scripts/portainer-sync.nu create ($name)`.

Prometheus finds the sidecar and the probe from the labels in `docker-compose.yaml`, so Grafana needs no change.
'
    mkdir $dir
    $compose | save ($dir | path join "docker-compose.yaml")
    $readme | save ($dir | path join "README.md")
    print $"Created services/($name). Next: edit the application service, then run nu scripts/validate.nu."
}
