# Check the repo before it deploys. The validate workflow runs this on each pull request and push
# to main, and Renovate merges its patch updates only when it passes. Run it locally with:
#
#   nu scripts/validate.nu            # all checks
#   nu scripts/validate.nu --no-tools # skip the checks that pull tool images (promtool, loki, ...)
#
# Needs Docker with Compose v2.

use lib/compose.nu [compose-variables]

# Images that may keep a floating tag, with the reason in the compose file.
const FLOATING_OK = [
    "steefdebruijn/docker-roonserver:debian-12-slim"
]

def repo-root [] { $env.FILE_PWD | path dirname }

def problem [check: string, file: string, message: string] {
    {check: $check, file: $file, problem: $message}
}

def compose-files [] {
    let root = (repo-root)
    glob ($root | path join "services/**/docker-compose.yaml") | sort | each {|f| $f | path relative-to $root }
}

# The service definitions that stacks extend (services/_shared/*.yaml).
def shared-files [] {
    let root = (repo-root)
    glob ($root | path join "services/_shared/*.yaml") | sort | each {|f| $f | path relative-to $root }
}

# Every variable set to a placeholder, so that required ones resolve.
def placeholder-env [file: string] {
    compose-variables $file | reduce --fold {} {|v, acc| $acc | insert $v.name "ci-placeholder" }
}

def compose-json [file: string] {
    with-env (placeholder-env $file) { ^docker compose -f $file config --format json | complete }
}

# Compose parses and interpolates the file, as Portainer does before a deploy.
def check-compose [files: list] {
    $files | each {|f|
        let result = (compose-json $f)
        if $result.exit_code != 0 { [(problem "compose" $f ($result.stderr | str trim))] } else { [] }
    } | flatten
}

# Every image has a version tag or a digest. A floating tag deploys whatever is newest on any commit.
def check-images [files: list] {
    $files | each {|f|
        open $f | get --optional services | default {} | items {|name, service|
            let image = ($service.image? | default "")
            if ($image | is-empty) or ($image | str contains '${') or ($image | str contains "@sha256:") or ($image in $FLOATING_OK) {
                null
            } else {
                let last = ($image | split row "/" | last)
                let tag = (if ($last | str contains ":") { $last | split row ":" | last } else { "" })
                if ($tag | is-empty) or $tag == "latest" {
                    problem "images" $f $"service ($name): ($image) has no version tag. Pin a version, or add it to FLOATING_OK in scripts/validate.nu with a reason."
                }
            }
        } | compact
    } | flatten
}

# ENVIRONMENT.md lists every variable that a compose file reads.
def check-environment-doc [files: list] {
    let doc = (open --raw ((repo-root) | path join "ENVIRONMENT.md"))
    $files | each {|f|
        compose-variables $f
        | where {|v| not ($doc | str contains $"`($v.name)`") }
        | each {|v| problem "environment" $f $"($v.name) is not in ENVIRONMENT.md." }
    } | flatten
}

# Run a tool from the image version that the grafana stack deploys.
# The tool images run as non-root users, so the folder and files must be readable by all.
def run-tool [image: string, dir: string, args: list] {
    ^docker pull --quiet $image | complete | ignore
    ^chmod -R a+rX $dir
    ^docker run --rm --network none -v $"($dir):/check:ro" ...$args | complete
}

# The Prometheus, Loki, Blackbox and Alloy configs of the grafana stack, checked by their own tools.
def check-telemetry-configs [] {
    let f = "services/grafana/docker-compose.yaml"
    let result = (compose-json $f)
    if $result.exit_code != 0 { return [] }  # check-compose reports it
    let stack = ($result.stdout | from json)
    let dir = (mktemp --directory)
    let configs = [
        [config, file, service, entrypoint, args];
        [prometheus-config, prometheus.yaml, prometheus, promtool, [check config --syntax-only /check/prometheus.yaml]]
        [loki-config, loki.yaml, loki, /usr/bin/loki, [-config.file=/check/loki.yaml -verify-config]]
        [blackbox-config, blackbox.yaml, blackbox, /bin/blackbox_exporter, [--config.file=/check/blackbox.yaml --config.check]]
        [alloy-config, config.alloy, alloy, /bin/alloy, [fmt /check/config.alloy]]
    ]
    let problems = ($configs | each {|c|
        let content = ($stack.configs | get --optional $c.config | get --optional content)
        if $content == null {
            problem "telemetry" $f $"config ($c.config) not found."
        } else {
            # `config` output escapes $ as $$, so that it loads again. The container gets single $.
            $content | str replace --all '$$' '$' | save --force ($dir | path join $c.file)
            let image = ($stack.services | get $c.service | get image)
            let out = (run-tool $image $dir [--entrypoint $c.entrypoint $image ...$c.args])
            if $out.exit_code != 0 {
                problem "telemetry" $f $"($c.config) fails ($c.entrypoint): ($out.stdout)($out.stderr | str trim)"
            }
        }
    } | compact)
    rm --recursive --force $dir
    $problems
}

# Panels inside rows, at any depth.
def panels [] {
    let p = $in
    $p | each {|x| [$x] ++ ($x.panels? | default [] | panels) } | flatten
}

# Each dashboard parses, has a uid that no other dashboard uses, and unique panel ids.
def check-dashboards [] {
    let root = (repo-root)
    let files = (glob ($root | path join "services/grafana/grafana/provisioning/dashboards/**/*.json") | sort)
    let parsed = ($files | each {|f|
        let rel = ($f | path relative-to $root)
        let r = (try { {file: $rel, json: (open --raw $f | from json)} } catch {|e| {file: $rel, error: $e.msg} })
        $r
    })
    let errors = ($parsed | where {|d| $d.error? != null } | each {|d| problem "dashboards" $d.file $"invalid JSON: ($d.error)" })
    let ok = ($parsed | where {|d| $d.error? == null })
    let uids = ($ok | each {|d| {file: $d.file, uid: ($d.json.uid? | default "")} })
    let missing = ($uids | where uid == "" | each {|d| problem "dashboards" $d.file "no uid." })
    let dupes = ($uids | where uid != "" | group-by uid | items {|uid, ds|
        if ($ds | length) > 1 { problem "dashboards" ($ds | get file | str join ", ") $"uid ($uid) is used more than once." }
    } | compact)
    let panel_dupes = ($ok | each {|d|
        $d.json.panels? | default [] | panels | get --optional id | compact | uniq --repeated
        | each {|id| problem "dashboards" $d.file $"panel id ($id) is used more than once." }
    } | flatten)
    $errors ++ $missing ++ $dupes ++ $panel_dupes
}

# The Grafana alert rules parse and have unique uids.
def check-alerts [] {
    let f = "services/grafana/grafana/provisioning/alerting/rules.yaml"
    let rules = (try { open ((repo-root) | path join $f) | get groups | get rules | flatten } catch {|e| return [(problem "alerts" $f $e.msg)] })
    $rules | get uid | uniq --repeated | each {|uid| problem "alerts" $f $"rule uid ($uid) is used more than once." }
}

def main [
    --no-tools  # skip the checks that run tool images
] {
    cd (repo-root)
    let all = (compose-files)
    # A file that is not valid YAML is reported once and left out of the other checks.
    let broken = ($all | each {|f| try { open $f | ignore; null } catch {|e| problem "yaml" $f $e.msg } } | compact)
    let files = ($all | where {|f| $f not-in ($broken | get --optional file | default []) })
    let problems = (
        $broken
        ++ (check-compose $files)
        ++ (check-images ($files ++ (shared-files)))
        ++ (check-environment-doc $files)
        ++ (check-dashboards)
        ++ (check-alerts)
        ++ (if $no_tools { [] } else { check-telemetry-configs })
    )
    if ($problems | is-empty) {
        print $"OK: ($files | length) stacks."
    } else {
        $problems | each {|p| print $"[($p.check)] ($p.file): ($p.problem)" }
        exit 1
    }
}
