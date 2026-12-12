# Helpers for reading the compose files of this repo, shared by the scripts.

# Every string in a parsed compose file, at any depth.
export def strings [] {
    let value = $in
    match ($value | describe | str replace --regex '<.*' '') {
        "string" => [$value]
        "record" => ($value | values | each {|v| $v | strings } | flatten)
        "list" | "table" => ($value | each {|v| $v | strings } | flatten)
        _ => []
    }
}

# The strings of a compose file, with those of the services it extends from other files
# (services/_shared/*.yaml), because Compose interpolates those with the stack's variables too.
export def compose-strings [file: path] {
    let doc = (open $file)
    let dir = ($file | path dirname)
    let extended = ($doc.services? | default {} | values | each {|service|
        let e = ($service.extends? | default null)
        if ($e | describe | str starts-with "record") and ($e.file? | is-not-empty) {
            open ($dir | path join $e.file) | get services | get $e.service | strings
        } else {
            []
        }
    } | flatten)
    ($doc | strings) ++ $extended
}

# The variables a compose file reads, as `${X}`, `${X:-default}`, `${X:?error}` or `$X`.
# `$$` is an escape for the container, not a variable.
# required: the stack breaks without it (no default); optional: it has a default.
export def compose-variables [file: path] {
    compose-strings $file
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
