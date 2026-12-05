# No shebang needed because this will be sourced into your main runtime.

# Check whether an existing compatibility entry is acceptable to leave untouched.
# Call before installation for each agent-specific path: an expected symlink or
# exact pointer passes, a hand-written or stale entry fails, and a missing path
# passes because it can still be created.
agent_compatibility_entry_is_supported() {
    target="$1"
    entry_path="$2"
    canonical="$3"
    expected_pointer_content="$4"

    [[ -e "$entry_path" || -L "$entry_path" ]] || return 0

    if [[ -L "$entry_path" ]]; then
        wanted="$canonical"
        [[ "$entry_path" != "$target/.github/copilot-instructions.md" ]] && wanted="../$canonical"
        [[ "$(readlink "$entry_path")" == "$wanted" ]] && return 0
        return 1
    fi

    [[ -f "$entry_path" && "$(cat "$entry_path")" == "$expected_pointer_content" ]] && return 0
    return 1
}

# Create a missing compatibility entry. Call after the canonical payload is
# installed: symlink mode is preferred, while pointer mode gives agents a
# one-hop instruction to follow when the filesystem cannot create symlinks.
agent_compatibility_entry_make() {
    target="$1"
    entry_path="$2"
    canonical="$3"
    pointer_content="$4"

    [[ -e "$entry_path" || -L "$entry_path" ]] && return 0

    entry_parent="$(dirname "$entry_path")"
    mkdir -p "$entry_parent"
    if [[ "$COMPAT_MODE" == "symlink" ]]; then
        wanted="$canonical"
        [[ "$entry_path" != "$target/.github/copilot-instructions.md" ]] || wanted="../$canonical"
        ln -s "$wanted" "$entry_path"
        entry_kind="compatibility symlink"
    else
        printf '%s\n' "$pointer_content" > "$entry_path"
        entry_kind="compatibility pointer"
    fi
    echo "wrote $entry_kind: ${entry_path#"$target"/}"
}
