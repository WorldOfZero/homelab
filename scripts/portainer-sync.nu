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
#   nu scripts/portainer-sync.nu config edit immich  # edit the values of one stack in $VISUAL or $EDITOR
#   nu scripts/portainer-sync.nu create immich     # create one stack (asks first)

const REPO_URL = "https://github.com/WorldOfZero/homelab"
const REPO_REF = "refs/heads/main"
const POLL_INTERVAL = "5m"

use lib/compose.nu compose-variables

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

def indent-of [line: string] { ($line | str length) - ($line | str trim --left | str length) }

# The lines of one stack in the text of the values file. This works on the text, not on parsed YAML, so
# that an edit of one stack keeps the comments and the format of the rest of the file.
#   start, end   the lines of the values, without the line of the key. end is exclusive.
#   key_at       the line of the key, or null when the file has no section for the stack
#   insert_at    the line for a new section, or null when the file has no `stacks:`
def find-section [lines: list<string>, stack: string] {
    let none = {key_at: null, insert_at: null, start: 0, end: 0, key_indent: 2}
    let rows = ($lines | enumerate)
    let top = ($rows | where {|r| $r.item =~ '^stacks\s*:' } | get --optional 0)
    if $top == null { return $none }
    if $top.item !~ '^stacks\s*:\s*(#.*)?$' {
        error make {msg: $"`stacks` is on one line in (values-file). Put each stack on its own line first."}
    }
    let content = {|r| ($r.item | str trim | is-not-empty) }
    # The first line at column 0 that is not a comment ends `stacks:`.
    let after = ($rows | skip ($top.index + 1))
    let stop = ($after | where {|r| $r.item =~ '^[^\s#]' } | get --optional 0.index | default ($lines | length))
    let block = ($after | where index < $stop)
    let last = ($block | where $content | where {|r| $r.item !~ '^#' } | get --optional index | append $top.index | math max)
    let first_key = ($block | where {|r| $r.item =~ '^\s+[^\s#]' } | get --optional 0.item)
    let key_indent = (if $first_key == null { 2 } else { indent-of $first_key })
    let key = ($block | where {|r|
        (indent-of $r.item) == $key_indent and ($r.item | str trim | parse --regex r#'^["']?(?<name>[^"':]+)["']?\s*:'# | get --optional 0.name) == $stack
    } | get --optional 0)
    if $key == null { return ($none | merge {insert_at: ($last + 1), key_indent: $key_indent}) }
    if $key.item !~ ':\s*(#.*)?$' {
        error make {msg: $"`($stack)` is on one line in (values-file). Put each variable on its own line first."}
    }
    let rest = ($block | where index > $key.index)
    let next = ($rest | where $content | where {|r| (indent-of $r.item) <= $key_indent } | get --optional 0.index | default $stop)
    let end = ($rest | where index < $next | where $content | get --optional index | append $key.index | math max) + 1
    {key_at: $key.index, insert_at: null, start: ($key.index + 1), end: $end, key_indent: $key_indent}
}

def section-indent [body: list<string>, key_indent: int] {
    let used = ($body | where {|l| $l | str trim | is-not-empty } | each {|l| indent-of $l })
    if ($used | is-empty) { $key_indent + 2 } else { $used | math min }
}

# The values of one stack as text, without their indent.
def read-section [text: string, stack: string] {
    let lines = ($text | lines)
    let at = (find-section $lines $stack)
    let body = ($lines | skip $at.start | first ($at.end - $at.start))
    let indent = (section-indent $body $at.key_indent)
    $body | each {|l| $l | str substring $indent.. } | str join "\n"
}

# The text of the values file with new values for one stack.
def write-section [text: string, stack: string, values: string] {
    let lines = ($text | lines)
    let at = (find-section $lines $stack)
    let old = ($lines | skip $at.start | first ($at.end - $at.start))
    let pad = ("" | fill --width (section-indent $old $at.key_indent))
    let body = ($values | lines | each {|l| if ($l | str trim | is-empty) { "" } else { $pad + $l } })
    let key = (("" | fill --width $at.key_indent) + $stack + ":")
    let result = if $at.key_at != null {
        ($lines | first $at.start) ++ $body ++ ($lines | skip $at.end)
    } else if $at.insert_at != null {
        ($lines | first $at.insert_at) ++ [$key] ++ $body ++ ($lines | skip $at.insert_at)
    } else {
        $lines ++ ["stacks:" $key] ++ $body
    }
    ($result | str join "\n") + "\n"
}

# The values of one stack from the text that the user edited. Fails when Compose cannot use them.
def parse-section [text: string] {
    let values = (try { $text | from yaml } catch {|e| error make {msg: $"This is not valid YAML: ($e.msg)"} } | default {})
    if not ($values | describe | str starts-with "record") {
        error make {msg: "Write one variable on each line, as NAME: value."}
    }
    let nested = ($values | items {|name, v| if ($v | describe) =~ '^(record|list|table)' { $name } } | compact)
    if ($nested | is-not-empty) {
        error make {msg: $"Each value must be text. Put quotes around the value of ($nested | str join ', ')."}
    }
    $values
}

# Open the values of one stack in the editor, until they are valid. Returns null when there is no change.
def edit-values [editor: string, tmp: string, initial: string] {
    $initial | save --force $tmp
    loop {
        # A shell runs the editor, because $EDITOR can have arguments, for example "code --wait".
        ^sh -c ($editor + ' "$1"') sh $tmp
        let raw = (open --raw $tmp | decode utf-8)
        if $raw == $initial { return null }
        let body = ($raw | lines | where {|l| $l !~ '^#:' } | str join "\n" | str trim --right)
        let problem = (try { parse-section $body | ignore; null } catch {|e| $e.msg })
        if $problem == null { return $body }
        print $problem
        if (input "Edit again? If not, your text is lost. [Y/n] " | str lowercase) == "n" { return null }
    }
}

def main [] {
    print "Usage: nu scripts/portainer-sync.nu plan | config edit <stack> | create <stack>"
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

# Edit the values of one stack in the values file, in $VISUAL or $EDITOR.
# The editor gets only the section of this stack, with a line for each required variable that has no value.
def "main config edit" [
    stack: string   # the folder under services/, for example immich or arr/radarr
] {
    let compose = (compose-files | where stack == $stack | get --optional 0)
    if $compose == null { error make {msg: $"No services/($stack)/docker-compose.yaml."} }
    let file = (values-file)
    let variables = (compose-variables $compose.file)
    let text = (if ($file | path exists) { open --raw $file | decode utf-8 } else { "" })
    let current = (read-section $text $stack)
    let values = (load-values)
    let own = ($values.stacks? | default {} | get --optional $stack | default {} | columns)
    let shared = ($values.shared? | default {} | columns)

    let missing = ($variables | where required | get name | where {|n| $n not-in $own and $n not-in $shared })
    let optional = ($variables | where not required | get name | where {|n| $n not-in $own and $n not-in $shared })
    let from_shared = ($variables | get name | where {|n| $n in $shared and $n not-in $own })
    # The script removes the lines that start with "#:" again.
    let help = ([
        $"#: Values of the stack ($stack). Write NAME: value, one on each line."
        (if ($from_shared | is-not-empty) { $"#: From `shared`, unless you set them here: ($from_shared | str join ', ')" })
        (if ($optional | is-not-empty) { $"#: Optional: ($optional | str join ', ')" })
    ] | compact)
    let initial = (($help ++ ($current | lines) ++ ($missing | each {|n| $"($n): " }) | str join "\n") + "\n")

    let editor = ([$env.VISUAL? $env.EDITOR? "vi"] | where {|e| $e | is-not-empty } | first)
    let tmp = (mktemp --tmpdir --suffix .yaml)  # mktemp makes it readable only by the user
    let edited = try {
        edit-values $editor $tmp $initial
    } catch {|e|
        rm --force $tmp
        error make {msg: $"The editor `($editor)` failed, and nothing changed: ($e.msg)"}
    }
    rm --force $tmp
    if $edited == null { print "No changes."; return }

    # Read the file again, because it can change while the editor is open.
    let before = (if ($file | path exists) { open --raw $file | decode utf-8 } else { "" })
    let after = (write-section $before $stack $edited)
    # Make sure that only this stack changed, before the file with all secrets is replaced.
    let others = {|t| $t | from yaml | default {} | update stacks {|d| $d.stacks? | default {} | reject --optional $stack } }
    let new = (parse-section $edited)
    let seed = "stacks:\n"
    let same = (do $others (if ($before =~ '(?m)^stacks\s*:') { $before } else { $before + "\n" + $seed })) == (do $others $after)
    if not $same or (($after | from yaml).stacks | get --optional $stack | default {}) != $new {
        error make {msg: $"Cannot change only `($stack)` in ($file), so nothing changed. Edit the file directly."}
    }
    if not ($file | path exists) {
        mkdir ($file | path dirname)
        touch $file
        ^chmod 600 $file
    }
    $after | save --force $file
    print $"Saved ($stack) in ($file)."

    let unknown = ($new | columns | where {|n| $n not-in ($variables | get name) })
    if ($unknown | is-not-empty) { print $"The compose file does not use: ($unknown | str join ', ')" }
    let have = (stack-env $stack $variables (load-values) | get --optional name | default [])
    let left = ($variables | where required | get name | where {|n| $n not-in $have })
    if ($left | is-not-empty) { print $"Still missing: ($left | str join ', ')" }
    print "If Portainer has this stack already, change its variables there too. This script does not change existing stacks."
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
