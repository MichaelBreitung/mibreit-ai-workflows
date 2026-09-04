#!/usr/bin/env bash
#
# Install a generic agent instruction set into a target repository.
#
# What gets installed is an overlay of two folders:
#     ../common/agent   shared skills and rules, maintained once for all workflows
#     ./agent           this workflow's own payload, copied last so it wins

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

source "$SCRIPT_DIR/lib/die.sh"
source "$SCRIPT_DIR/lib/git_is_workspace_folder_dirty.sh"
source "$SCRIPT_DIR/lib/workflow_id.sh"

usage() {
    cat <<'EOF'
Install the agent instruction set into a target repository.

Usage: onboarding.sh [-w ADD|IDD] [-a copilot|claude|codex] [TARGET_REPO]

Options:
  -w, --workflow <name>  workflow to install (ADD or IDD). Default is ADD.
  -a, --agent <name>     agent to install for: copilot, claude or codex.
                         Asked interactively when omitted.
  -h, --help             show this message.

Arguments:
  TARGET_REPO            repository to install into (default: current directory).

Nothing is written before the script has listed what changes and you confirmed it.

Afterwards, run the `onboarding` skill in a new agent session inside the target
repository to fill in the repository-specific values.
EOF
    exit "${1:-0}"
}

WORKFLOW="ADD"
AGENT=""
TARGET="."
while [[ $# -gt 0 ]]; do
    case "$1" in
        -w|--workflow) WORKFLOW="${2:-}"; shift 2 ;;
        -a|--agent)    AGENT="${2:-}"; shift 2 ;;
        -h|--help)     usage 0 ;;
        -*)            echo "unknown option: $1" >&2; usage 1 ;;
        *)             TARGET="$1"; shift ;;
    esac
done

[[ -d "$TARGET" ]] || die "target is not a directory: $TARGET"
TARGET="$(cd "$TARGET" && pwd)"

# ADD is default workflow
WORKFLOW_DIR=""
case "$WORKFLOW" in
    ADD|add) WORKFLOW_DIR="$BASE_DIR/architecture-driven-design" ;;
    IDD|idd) WORKFLOW_DIR="$BASE_DIR/idea-driven-design" ;;
    *) die "unknown workflow: $WORKFLOW (expected ADD or IDD)" ;;
esac

WORKFLOW_AGENT="$WORKFLOW_DIR/agent"
COMMON_AGENT="$BASE_DIR/common/agent"

# ------------------------------------------------------------ assemble payload

PAYLOAD="$(mktemp -d)"
STASH="$(mktemp -d)"
trap 'rm -rf "$PAYLOAD" "$STASH"' EXIT

cp -R "$COMMON_AGENT/." "$PAYLOAD/"
cp -R "$WORKFLOW_AGENT/." "$PAYLOAD/"
echo "payload: common/agent + ${WORKFLOW_DIR#"$BASE_DIR"/}/agent"


# ---------------------------------------------------------------- agent layout

if [[ -z "$AGENT" ]]; then
    echo "Which agent is this instruction set for?"
    echo "  1) copilot   -> .github/copilot-instructions.md"
    echo "  2) claude    -> .claude/CLAUDE.md   + CLAUDE.md pointer"
    echo "  3) codex     -> .agents/AGENTS.md   + AGENTS.md pointer"
    read -r -p "choice [1]: " choice
    case "${choice:-1}" in
        1|copilot) AGENT=copilot ;;
        2|claude)  AGENT=claude ;;
        3|codex)   AGENT=codex ;;
        *) die "invalid choice: $choice" ;;
    esac
fi

case "$AGENT" in
    copilot) AGENT_ROOT=".github";  GUIDELINES_FILE="copilot-instructions.md"; POINTER="" ;;
    claude)  AGENT_ROOT=".claude";  GUIDELINES_FILE="CLAUDE.md";               POINTER="CLAUDE.md" ;;
    codex)   AGENT_ROOT=".agents";  GUIDELINES_FILE="AGENTS.md";               POINTER="AGENTS.md" ;;
    *) die "unsupported agent: $AGENT (expected copilot, claude or codex)" ;;
esac

# A repository follows one workflow, in one agent root. A second root would leave
# two instruction sets behind with nothing to say which one the agent follows.
# Stop and let the developer choose.
for other_root in .github .claude .agents; do
    [[ "$other_root" == "$AGENT_ROOT" ]] && continue
    [[ -d "$TARGET/$other_root" ]] || continue
    die "$other_root/ already exists in the target repository
install into that one instead (-a), or delete it first"
done

DEST="$TARGET/$AGENT_ROOT"


# ---------------------------------------------------------- workflow identity

[[ -f "$PAYLOAD/workflow.json" ]] || die "workflow identity not found: $WORKFLOW_AGENT/workflow.json
every workflow ships one; restore it before installing"

NEW_WORKFLOW="$(workflow_id "$PAYLOAD/workflow.json")"
[[ -n "$NEW_WORKFLOW" ]] || die "no workflow name in $WORKFLOW_AGENT/workflow.json
expected a line like: \"workflow\": \"architecture-driven-design\""

INSTALLED_WORKFLOW=""
[[ -f "$DEST/workflow.json" ]] && INSTALLED_WORKFLOW="$(workflow_id "$DEST/workflow.json")"

SWITCH=0
REFRESH=0
PRUNE=()
if [[ -n "$INSTALLED_WORKFLOW" ]] && [[ "$INSTALLED_WORKFLOW" != "$NEW_WORKFLOW" ]]; then
    SWITCH=1
    echo
    echo "$AGENT_ROOT/ follows the '$INSTALLED_WORKFLOW' workflow, not '$NEW_WORKFLOW'."
    echo "Switching replaces it completely:"
    echo "  - $AGENT_ROOT/ is backed up, then written from scratch"
    echo "  - project.md, token-mapping.json and any working memory are dropped"
    echo "  - the 'onboarding' skill has to run again afterwards"
    git_is_workspace_folder_dirty "$TARGET" "$AGENT_ROOT" && echo "  - $AGENT_ROOT/ has uncommitted changes: the backup is their only copy"

    read -r -p "switch to '$NEW_WORKFLOW'? [y/N]: " reply
    [[ "$reply" == [yY]* ]] || { echo "aborted"; exit 1; }
else
    REFRESH=1
fi


# ------------------------------------------------------- protect local content
#
# A refresh keeps what belongs to the repository: project.md is the onboarding
# result and is never replaced, and a workflow's working-memory file is only
# replaced while it still is the untouched skeleton.
#
# A switch keeps nothing: those answers describe the workflow being replaced.

PRESERVE=()
MEMORY_FILES=(
    "context/current-feature.md"
    "context/current-slice.md"
)
if [[ $SWITCH -eq 0 ]]; then
    [[ -f "$DEST/project.md" ]] && PRESERVE+=("project.md")
    for memory_file in "${MEMORY_FILES[@]}"; do
        [[ -f "$DEST/$memory_file" ]] || continue
        [[ -f "$PAYLOAD/$memory_file" ]] && cmp -s "$PAYLOAD/$memory_file" "$DEST/$memory_file" && continue
        PRESERVE+=("$memory_file")
    done
fi

# Payload-owned ticket-system profiles are mutually exclusive. On a refresh,
# collect repository profiles the payload no longer ships so their removal can
# be announced and backed up with every other payload change.
if [[ $SWITCH -eq 0 && -d "$DEST/ticket-systems" ]]; then
    while IFS= read -r profile; do
        relative="${profile#"$DEST/"}"
        [[ -f "$PAYLOAD/$relative" ]] || PRUNE+=("$relative")
    done < <(find "$DEST/ticket-systems" -type f)
fi

if [[ ${#PRESERVE[@]} -gt 0 ]]; then
    echo "Keeping local content in $AGENT_ROOT/:"
    printf '  %s\n' "${PRESERVE[@]}"
fi


# ------------------------------------------------------------ report and guard
#
# On a switch the whole agent root goes and the developer has already agreed to
# that, so there is nothing left to report file by file.

OVERWRITES=()
if [[ $SWITCH -eq 0 ]]; then
    while IFS= read -r rel; do
        [[ -f "$DEST/$rel" ]] || continue
        skip=0
        for keep in "${PRESERVE[@]:-}"; do [[ "$rel" == "$keep" ]] && skip=1; done
        [[ $skip -eq 1 ]] && continue
        cmp -s "$PAYLOAD/$rel" "$DEST/$rel" || OVERWRITES+=("$rel")
    done < <(cd "$PAYLOAD" && find . -type f | sed 's|^\./||')
fi

if [[ ${#OVERWRITES[@]} -gt 0 || ${#PRUNE[@]} -gt 0 ]]; then
    if [[ ${#OVERWRITES[@]} -gt 0 ]]; then
        echo "The following files in $AGENT_ROOT/ will be replaced:"
        printf '  %s\n' "${OVERWRITES[@]}"
    fi
    if [[ ${#PRUNE[@]} -gt 0 ]]; then
        echo "The following inactive ticket-system profiles in $AGENT_ROOT/ will be removed:"
        printf '  %s\n' "${PRUNE[@]}"
    fi
    git_is_workspace_folder_dirty "$TARGET" "$AGENT_ROOT" && echo "  ($AGENT_ROOT/ has uncommitted changes: the backup is their only copy)"
    read -r -p "continue? [y/N]: " reply
    [[ "$reply" == [yY]* ]] || { echo "aborted"; exit 1; }
fi

# A refresh with an installed workflow id is already covered by the overwrite
# prompt above, or makes no payload changes at all. A fresh install has no such
# prompt, so ask before creating the agent root or writing its first files.
if [[ $REFRESH -eq 1 && -z "$INSTALLED_WORKFLOW" ]]; then
    echo
    if [[ -e "$DEST" ]]; then
        echo "The existing $AGENT_ROOT/ has no workflow identity. Add the '$NEW_WORKFLOW' payload to it?"
        echo "Payload files that already exist are listed above if they differ."
    else
        echo "Create $AGENT_ROOT/ with the '$NEW_WORKFLOW' payload?"
    fi
    printf '  '
    (cd "$PAYLOAD" && find . -type f | sed 's|^\./||' | sort | sed '$!s/$/, /' | tr -d '\n')
    printf '\n'
    if [[ -n "$POINTER" && ! -e "$TARGET/$POINTER" ]]; then
        echo "A new repo-root pointer will also be written: $POINTER"
    fi
    read -r -p "continue? [y/N]: " reply
    [[ "$reply" == [yY]* ]] || { echo "aborted"; exit 1; }
fi


# -------------------------------------------------------------------- backup

if [[ ${#OVERWRITES[@]} -gt 0 ]] || [[ ${#PRUNE[@]} -gt 0 ]] || [[ $SWITCH -eq 1 ]]; then
    BACKUP="$DEST.bak.$(date +%Y%m%d-%H%M%S)"
    cp -R "$DEST" "$BACKUP"
    echo "backup: ${BACKUP#"$TARGET"/}"
fi


# -------------------------------------------------------------------- install
#
# A plain copy cannot preserve the local files, so move them aside, lay down the
# payload, and put them back.
#
# PRESERVE was filled from files found under $DEST, so on a fresh install it is
# empty and this first loop does nothing — it never reads a $DEST that does not
# exist yet.

for keep in "${PRESERVE[@]:-}"; do
    [[ -n "$keep" ]] || continue
    mkdir -p "$STASH/$(dirname "$keep")"
    cp "$DEST/$keep" "$STASH/$keep"
done

# A switch starts from an empty agent root: nothing of the previous workflow may
# survive as a leftover the agent would still read.
if [[ $SWITCH -eq 1 ]]; then
    rm -rf "$DEST"
fi

mkdir -p "$DEST"
cp -R "$PAYLOAD/." "$DEST/"

for keep in "${PRESERVE[@]:-}"; do
    [[ -n "$keep" ]] || continue
    cp "$STASH/$keep" "$DEST/$keep"
done

for profile in "${PRUNE[@]:-}"; do
    [[ -n "$profile" ]] || continue
    rm "$DEST/$profile"
done
if [[ ${#PRUNE[@]} -gt 0 ]]; then
    find "$DEST/ticket-systems" -type d -empty -delete 2>/dev/null || true
fi

# The guidelines file is what the agent actually loads, so its name is dictated
# by the agent, not by us.
if [[ "$GUIDELINES_FILE" != "guidelines/AGENTS.md" ]]; then
    mkdir -p "$DEST/$(dirname "$GUIDELINES_FILE")"
    mv "$DEST/guidelines/AGENTS.md" "$DEST/$GUIDELINES_FILE"
    rmdir "$DEST/guidelines" 2>/dev/null || true
fi

# A repo-root pointer registers the instructions with agents that only read the
# repository root. An existing file is never touched — it may be hand-written.
if [[ -n "$POINTER" ]]; then
    if [[ -e "$TARGET/$POINTER" ]]; then
        echo "note: $POINTER already exists in the repo root — left untouched;"
        echo "      make sure it points at $AGENT_ROOT/$GUIDELINES_FILE"
    else
        printf 'Read [%s](%s)\n' "$GUIDELINES_FILE" "$AGENT_ROOT/$GUIDELINES_FILE" > "$TARGET/$POINTER"
        echo "wrote pointer: $POINTER"
    fi
fi


# ------------------------------------------------------------------ substitute

while IFS= read -r file; do
    sed -i \
        -e "s|{{AGENT_ROOT}}|$AGENT_ROOT|g" \
        -e "s|{{GUIDELINES_FILE}}|$GUIDELINES_FILE|g" \
        "$file"
done < <(find "$DEST" -type f -name '*.md')


# ------------------------------------------------------- repository token refresh

REFRESHED=0
if [[ -f "$DEST/token-mapping.json" ]]; then
    if command -v jq >/dev/null 2>&1; then
        bash "$DEST/resolve-tokens.sh" "$DEST"
        REFRESHED=1
    else
        echo "warning: jq not found — repository tokens were not re-resolved; install jq and re-run" >&2
    fi
fi


# ---------------------------------------------------------------- verification

leftover="$(grep -rl -e '{{AGENT_ROOT}}' -e '{{GUIDELINES_FILE}}' "$DEST" || true)"
[[ -z "$leftover" ]] || die "agent-layout placeholders left unresolved in:
$leftover"

echo
if [[ $SWITCH -eq 1 ]]; then
    echo "Switched $AGENT_ROOT/ from '$INSTALLED_WORKFLOW' to '$NEW_WORKFLOW' for $AGENT."
    echo "The previous install is in ${BACKUP#"$TARGET"/} — it still holds the old"
    echo "project.md and token-mapping.json to look values up in while onboarding."
else
    echo "Installed the agent instruction set into $AGENT_ROOT/ for $AGENT."
fi
if [[ $REFRESHED -eq 1 ]]; then
    echo "Repository tokens were already resolved once — refreshed them automatically."
    echo "Review the result and commit it."
else
    echo
    echo "Next:"
    echo "  1. Start a new agent session so the skills under $AGENT_ROOT/skills/ are picked up."
    echo "  2. Verify the agent lists the 'onboarding' skill."
    echo "  3. Run the 'onboarding' skill — it fills $AGENT_ROOT/project.md, builds"
    echo "     token-mapping.json, and resolves the remaining {{...}} placeholders."
    echo "  4. Review the result and commit it."
    echo
    echo "Note: refreshing this install later requires jq on PATH to re-resolve the"
    echo "repository tokens automatically."
fi
