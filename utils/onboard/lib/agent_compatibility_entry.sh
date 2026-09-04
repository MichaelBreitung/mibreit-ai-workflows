# No shebang needed because this will be sourced into your main runtime.
#
# Create the agent entry that points at the canonical instruction file. Prefer a
# symlink; when the target filesystem cannot create one, write a small pointer
# file that the agent follows to the canonical file.
#
# Usage:
#   agent_compatibility_entry_is_supported TARGET ENTRY_PATH CANONICAL POINTER_CONTENT
#   agent_compatibility_entry_make TARGET ENTRY_PATH CANONICAL POINTER_CONTENT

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
