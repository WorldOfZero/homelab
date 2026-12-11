# Create the Portainer stacks for this repo, and check their variables.
#
# Each `services/**/docker-compose.yaml` is one stack, deployed from Git with automatic
# updates (polling every 5 minutes), the same settings as in `services/portainer/README.md`.
# Existing stacks are matched by their compose file path, not by name.
#
# Needs:
#   PORTAINER_URL    for example https://portainer.example.ts.net (no trailing slash)
#   PORTAINER_TOKEN  an access token (My account > Access tokens)
#   A values file outside the repo, by default ~/.config/homelab/stack-env.yaml:
#
#     shared:            # offered to every stack that uses the variable
#       TS_AUTHKEY: tskey-...
#     stacks:            # per stack, by its folder under services/ (for example arr/radarr)
#       immich:
#         IMMICH_DB_PASSWORD: ...
#
# Usage:
#   nu scripts/portainer-sync.nu plan              # what exists, what is missing
#   nu scripts/portainer-sync.nu create immich     # create one stack (asks first)

const REPO_URL = "https://github.com/WorldOfZero/homelab"
const REPO_REF = "refs/heads/main"
const POLL_INTERVAL = "5m"

def repo-root [] { $env.FILE_PWD | path dirname }

def values-file [] {
    $env.HOMELAB_STACK_ENV? | default ($nu.home-dir | path join ".config/homelab/stack-env.yaml")
}

def load-values [] {
    let file = (values-file)
    if ($file | path exists) { open $file } else { {shared: {}, stacks: {}} }
}

def api [method: string, path: string, body?: any] {
    let url = $env.PORTAINER_URL? | default ""
    let token = $env.PORTAINER_TOKEN? | default ""
    if ($url | is-empty) or ($token | is-empty) {
        error make {msg: "Set PORTAINER_URL and PORTAINER_TOKEN."}
    }
    let headers = {"X-API-Key": $token}
    match $method {
        "GET" => (http get --headers $headers $"($url)/api($path)")
        "POST" => (http post --headers $headers --content-type application/json $"($url)/api($path)" ($body | to json))
    }
}

# Every string in a parsed compose file, at any depth.
def strings [] {
    let value = $in
    match ($value | describe | str replace --regex '<.*' '') {
        "string" => [$value]
        "record" => ($value | values | each {|v| $v | strings } | flatten)
        "list" | "table" => ($value | each {|v| $v | strings } | flatten)
        _ => []
    }
}

# The variables a compose file reads, as `${X}`, `${X:-default}`, `${X:?error}` or `$X`.
# `$$` is an escape for the container, not a variable.
# required: the stack breaks without it (no default); optional: it has a default.
export def compose-variables [file: path] {
    open $file
    | strings
    | each {|s|
        $s
        | str replace --all '$$' ''
        | parse --regex '\$(?:\{(?<braced>[A-Za-z_][A-Za-z0-9_]*)(?<op>:?[-?+])?|(?<bare>[A-Za-z_][A-Za-z0-9_]*))'
        | each {|m| {name: ([$m.braced $m.bare] | where {|x| $x | is-not-empty } | first), op: $m.op} }
    }
    | flatten
    | group-by name
    | items {|name, uses|
        {name: $name, required: ($uses | all {|u| ($u.op | default "" | str trim --char ':') not-in ["-", "+"] })}
    }
}

def compose-files [] {
    let root = (repo-root)
    glob ($root | path join "services/**/docker-compose.yaml")
    | each {|f|
        let rel = ($f | path relative-to $root)
        let dir = ($rel | path dirname | str replace --regex '^services/' '')
        {
            stack: $dir
            name: ($dir | path basename | str lowercase | str replace --all --regex '[^a-z0-9_-]' '-')
            compose: $rel
            file: $f
        }
    }
    | sort-by stack
}

def endpoint-id [] {
    let endpoints = (api GET "/endpoints")
    if ($endpoints | length) != 1 {
        error make {msg: $"Expected one Portainer environment, found ($endpoints | length). Set PORTAINER_ENDPOINT_ID."}
    }
    $env.PORTAINER_ENDPOINT_ID? | default ($endpoints | first | get Id) | into int
}

# Values for the variables of one stack: its own section first, then `shared`.
def stack-env [stack: string, variables: list, values: record] {
    let own = ($values.stacks? | default {} | get --optional $stack | default {})
    let shared = ($values.shared? | default {})
    $variables
    | each {|v|
        let value = ($own | get --optional $v.name | default ($shared | get --optional $v.name))
        if $value != null { {name: $v.name, value: ($value | into string)} }
    }
    | compact
}

def main [] {
    print "Usage: nu scripts/portainer-sync.nu plan | create <stack>"
}

# Show each stack: in Portainer or not (with its ID), with Git updates or not, and the required variables it lacks.
def "main plan" [] {
    let stacks = (api GET "/stacks")
    let values = (load-values)
    compose-files | each {|c|
        let deployed = ($stacks | where {|s| ($s.GitConfig?.ConfigFilePath? | default "") == $c.compose } | get --optional 0)
        let required = (compose-variables $c.file | where required | get name)
        let have = if $deployed == null {
            stack-env $c.stack (compose-variables $c.file) $values | get --optional name | default []
        } else {
            $deployed.Env? | default [] | get --optional name | default []
        }
        {
            stack: $c.stack
            portainer: (if $deployed == null { "missing" } else { $deployed.Name })
            id: (if $deployed == null { null } else { $deployed.Id })  # the stack_id in the "Portainer cannot deploy a stack" alert
            git_updates: (if $deployed == null { "" } else if ($deployed.AutoUpdate?.Interval? | is-empty) { "off" } else { $deployed.AutoUpdate.Interval })
            missing_variables: ($required | where {|n| $n not-in $have } | str join ", ")
        }
    }
}

# Create one stack from Git, with automatic updates and its variables from the values file.
def "main create" [
    stack: string   # the folder under services/, for example immich or arr/radarr
    --yes (-y)      # do not ask before creating
] {
    let compose = (compose-files | where stack == $stack | get --optional 0)
    if $compose == null { error make {msg: $"No services/($stack)/docker-compose.yaml."} }

    let existing = (api GET "/stacks" | where {|s| ($s.GitConfig?.ConfigFilePath? | default "") == $compose.compose })
    if ($existing | is-not-empty) {
        error make {msg: $"Portainer already has ($compose.compose) as stack '($existing.0.Name)'."}
    }

    let variables = (compose-variables $compose.file)
    let stack_env = (stack-env $stack $variables (load-values))
    let missing = ($variables | where required | get name | where {|n| $n not-in ($stack_env | get --optional name | default []) })
    if ($missing | is-not-empty) {
        error make {msg: $"Add these to (values-file) under stacks.($stack) or shared: ($missing | str join ', ')"}
    }

    let body = {
        name: $compose.name
        repositoryURL: $REPO_URL
        repositoryReferenceName: $REPO_REF
        composeFile: $compose.compose
        repositoryAuthentication: false
        env: $stack_env
        autoUpdate: {interval: $POLL_INTERVAL, forceUpdate: false, forcePullImage: false}
    }
    print $"Stack '($compose.name)' from ($compose.compose), Git updates every ($POLL_INTERVAL), variables: ($stack_env | get --optional name | default [] | str join ', ')"
    if not $yes and (input "Create it? [y/N] " | str lowercase) != "y" { return }

    let created = (api POST $"/stacks/create/standalone/repository?endpointId=(endpoint-id)" $body)
    print $"Created stack ($created.Id)."
}
