#!/usr/bin/env bash
#
# Install the generic agent instruction set into a target repository.
#
# What gets installed is an overlay of two folders:
#     ../common/agent   shared skills and rules, maintained once for all workflows
#     ./agent           this workflow's own payload, copied last so it wins
#
# This script resolves the *agent layout* only ({{AGENT_ROOT}}, {{GUIDELINES_FILE}}).
# The repository-specific values ({{DOC_ROOT}}, {{TRUNK_BRANCH}}, {{TICKET_SYSTEM}},
# {{TICKET_PROFILE}}, {{SCRATCH_DIR}}) and the documentation map need a look at the
# codebase, so they are filled in afterwards by the `onboarding` skill.
#
set -euo pipefail

# WORKFLOW_DIR    this workflow's directory — holds this script and its agent/
# COLLECTION_DIR  the collection root above it — holds common/ and every workflow
WORKFLOW_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COLLECTION_DIR="$(dirname "$WORKFLOW_DIR")"

WORKFLOW_AGENT="$WORKFLOW_DIR/agent"
COMMON_AGENT="$COLLECTION_DIR/common/agent"

AGENT=""
TARGET="."
FORCE=0

usage() {
    cat <<'EOF'
Install the agent instruction set into a target repository.

Usage: onboarding.sh [-a copilot|claude|codex] [-f] [TARGET_REPO]

Options:
  -a, --agent <name>   agent to install for: copilot, claude or codex.
                       Asked interactively when omitted.
  -f, --force          install even when the agent root has uncommitted changes.
  -h, --help           show this message.

Arguments:
  TARGET_REPO          repository to install into (default: current directory).

Afterwards, run the `onboarding` skill in a new agent session inside the target
repository to fill in the repository-specific values.
EOF
    exit "${1:-0}"
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -a|--agent) AGENT="${2:-}"; shift 2 ;;
        -f|--force) FORCE=1; shift ;;
        -h|--help)  usage 0 ;;
        -*)         echo "unknown option: $1" >&2; usage 1 ;;
        *)          TARGET="$1"; shift ;;
    esac
done

die() { echo "error: $*" >&2; exit 1; }

[[ -d "$WORKFLOW_AGENT" ]] || die "workflow payload not found: $WORKFLOW_AGENT"
[[ -d "$COMMON_AGENT" ]] || die "shared payload not found: $COMMON_AGENT
run this script from a full clone of the workflow collection, not from a copy of
the workflow directory alone"
[[ -d "$TARGET" ]]  || die "target is not a directory: $TARGET"
TARGET="$(cd "$TARGET" && pwd)"

# ----------------------------------------------------------- assemble payload
#
# $PAYLOAD is a staging copy of exactly what the agent root should contain:
# common/agent first, this workflow's agent/ on top, so a workflow file with the
# same path replaces the shared one. Everything below — the diff report, the
# install copy, the token substitution and the final verification — reads
# $PAYLOAD alone and never looks at the two sources again.

# Two scratch directories, both deleted by the EXIT trap however the script ends
# (bash keeps a single EXIT trap, so they are registered together, here):
#   PAYLOAD  the assembled payload described above
#   STASH    keeps the target's own files aside while the payload is copied over
PAYLOAD="$(mktemp -d)"
STASH="$(mktemp -d)"
trap 'rm -rf "$PAYLOAD" "$STASH"' EXIT

cp -R "$COMMON_AGENT/." "$PAYLOAD/"
cp -R "$WORKFLOW_AGENT/." "$PAYLOAD/"
echo "payload: common/agent + ${WORKFLOW_DIR#"$COLLECTION_DIR"/}/agent"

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
    claude)  AGENT_ROOT=".claude";  GUIDELINES_FILE="CLAUDE.md";            POINTER="CLAUDE.md" ;;
    codex)   AGENT_ROOT=".agents";  GUIDELINES_FILE="AGENTS.md";            POINTER="AGENTS.md" ;;
    *) die "unsupported agent: $AGENT (expected copilot, claude or codex)" ;;
esac

DEST="$TARGET/$AGENT_ROOT"

# ------------------------------------------------------- protect local content

# project.md is the onboarding result for the target repo and is never replaced.
# current-feature.md is only replaced while it still is the untouched skeleton.
PRESERVE=()
[[ -f "$DEST/project.md" ]] && PRESERVE+=("project.md")
if [[ -f "$DEST/context/current-feature.md" ]] \
   && ! cmp -s "$DEST/context/current-feature.md" "$PAYLOAD/context/current-feature.md"; then
    PRESERVE+=("context/current-feature.md")
fi

# ------------------------------------------------------------ report and guard

OVERWRITES=()
while IFS= read -r rel; do
    [[ -f "$DEST/$rel" ]] || continue
    skip=0
    for keep in "${PRESERVE[@]:-}"; do [[ "$rel" == "$keep" ]] && skip=1; done
    [[ $skip -eq 1 ]] && continue
    cmp -s "$PAYLOAD/$rel" "$DEST/$rel" || OVERWRITES+=("$rel")
done < <(cd "$PAYLOAD" && find . -type f | sed 's|^\./||')

if [[ ${#OVERWRITES[@]} -gt 0 ]]; then
    echo "The following files in $AGENT_ROOT/ will be replaced:"
    printf '  %s\n' "${OVERWRITES[@]}"

    if [[ -d "$TARGET/.git" ]] && [[ $FORCE -eq 0 ]]; then
        dirty="$(git -C "$TARGET" status --porcelain -- "$AGENT_ROOT" 2>/dev/null || true)"
        [[ -n "$dirty" ]] && die "$AGENT_ROOT/ has uncommitted changes — commit them or re-run with --force"
    fi

    read -r -p "continue? [y/N]: " reply
    [[ "$reply" == [yY]* ]] || { echo "aborted"; exit 1; }

    backup="$DEST.bak.$(date +%Y%m%d-%H%M%S)"
    cp -R "$DEST" "$backup"
    echo "backup: ${backup#"$TARGET"/}"
fi

if [[ ${#PRESERVE[@]} -gt 0 ]]; then
    echo "kept (local content):"
    printf '  %s\n' "${PRESERVE[@]}"
fi

# -------------------------------------------------------------------- install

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

# Everything above this line only read the target, so aborting at the prompt left
# it untouched; $DEST is created here, at the first actual write.
mkdir -p "$DEST"
cp -R "$PAYLOAD/." "$DEST/"

for keep in "${PRESERVE[@]:-}"; do
    [[ -n "$keep" ]] || continue
    cp "$STASH/$keep" "$DEST/$keep"
done

# The guidelines file is what the agent actually loads, so its name is dictated
# by the agent, not by us.
if [[ "$GUIDELINES_FILE" != "guidelines/AGENTS.md" ]]; then
    mkdir -p "$DEST/$(dirname "$GUIDELINES_FILE")"
    mv "$DEST/guidelines/AGENTS.md" "$DEST/$GUIDELINES_FILE"
    rmdir "$DEST/guidelines" 2>/dev/null || true
fi

# ---------------------------------------------------------------- substitution

while IFS= read -r file; do
    sed -i \
        -e "s|{{AGENT_ROOT}}|$AGENT_ROOT|g" \
        -e "s|{{GUIDELINES_FILE}}|$GUIDELINES_FILE|g" \
        "$file"
done < <(find "$DEST" -type f -name '*.md')

# ------------------------------------------------------- repository token refresh
#
# token-mapping.json is a per-repo artifact created once by the `onboarding`
# skill; it never ships in the payload, so cp -R above never touches it and
# its mere presence means this repo was onboarded before. If so, cp -R just
# resurrected every ticket-system profile from the payload (including ones
# deliberately pruned) — re-prune them, then re-resolve the repository tokens
# the same deterministic way the skill did the first time.
REFRESHED=0
if [[ -f "$DEST/token-mapping.json" ]]; then
    if command -v jq >/dev/null 2>&1; then
        active="$(jq -r '.TICKET_PROFILE' "$DEST/token-mapping.json")"
        while IFS= read -r profile; do
            rel="ticket-systems/$(basename "$profile")"
            [[ "$rel" == "$active" ]] && continue
            rm -f "$profile"
        done < <(find "$DEST/ticket-systems" -maxdepth 1 -type f -name '*.md')

        bash "$DEST/resolve-tokens.sh" "$DEST"
        REFRESHED=1
    else
        echo "warning: jq not found — repository tokens were not re-resolved; install jq and re-run" >&2
    fi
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

# ---------------------------------------------------------------- verification

leftover="$(grep -rl -e '{{AGENT_ROOT}}' -e '{{GUIDELINES_FILE}}' "$DEST" || true)"
[[ -z "$leftover" ]] || die "agent-layout placeholders left unresolved in:
$leftover"

echo
echo "Installed the agent instruction set into $AGENT_ROOT/ for $AGENT."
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

