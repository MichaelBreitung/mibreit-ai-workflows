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

usage() {
    cat <<'EOF'
Install the agent instruction set into a target repository.

Usage: onboarding.sh [-a copilot|claude|codex] [TARGET_REPO]

Options:
  -a, --agent <name>   agent to install for: copilot, claude or codex.
                       Asked interactively when omitted.
  -h, --help           show this message.

Arguments:
  TARGET_REPO          repository to install into (default: current directory).

Nothing is written before the script has listed what changes and you confirmed it.

Afterwards, run the `onboarding` skill in a new agent session inside the target
repository to fill in the repository-specific values.
EOF
    exit "${1:-0}"
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -a|--agent) AGENT="${2:-}"; shift 2 ;;
        -h|--help)  usage 0 ;;
        -*)         echo "unknown option: $1" >&2; usage 1 ;;
        *)          TARGET="$1"; shift ;;
    esac
done

die() { echo "error: $*" >&2; exit 1; }

# Uncommitted changes in the agent root are worth saying out loud before a
# confirmation prompt, because the timestamped backup is then the only copy of
# them. They are not a reason to refuse: the prompt is the gate.
# Reads $TARGET and $AGENT_ROOT, so it is only called once the layout is known.
agent_root_is_dirty() {
    [[ -d "$TARGET/.git" ]] || return 1
    [[ -n "$(git -C "$TARGET" status --porcelain -- "$AGENT_ROOT" 2>/dev/null || true)" ]]
}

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

# ---------------------------------------------------------- workflow identity
#
# Every workflow ships agent/workflow.json, so the installed copy says which
# workflow a repository follows. Comparing it with the payload's tells a refresh
# of this workflow apart from a *switch* to a different one.
#
# A switch is hard: the agent root is backed up and then written from scratch, so
# that no skill, rule or answer of the previous workflow is left behind for the
# agent to read by accident. Its project.md and resolved tokens live on only in
# the backup, and this workflow has to be onboarded from scratch afterwards.
workflow_id() { sed -n 's/.*"workflow"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1"; }

# The payload's identity has to be readable: without it every install would look
# like a refresh, and a switch away from another workflow would go unnoticed.
[[ -f "$PAYLOAD/workflow.json" ]] || die "workflow identity not found: $WORKFLOW_AGENT/workflow.json
every workflow ships one; restore it before installing"
NEW_WORKFLOW="$(workflow_id "$PAYLOAD/workflow.json")"
[[ -n "$NEW_WORKFLOW" ]] || die "no workflow name in $WORKFLOW_AGENT/workflow.json
expected a line like: \"workflow\": \"architecture-driven-design\""

# A repository follows one workflow, in one agent root — and the identity above
# only sees $DEST, so a second root would leave two instruction sets behind with
# nothing to say which one the agent follows. Stop and let the developer choose.
for other_root in .github .claude .agents; do
    [[ "$other_root" == "$AGENT_ROOT" ]] && continue
    [[ -d "$TARGET/$other_root" ]] || continue
    die "$other_root/ already exists in the target repository
install into that one instead (-a), or delete it first"
done

INSTALLED_WORKFLOW=""
[[ -f "$DEST/workflow.json" ]] && INSTALLED_WORKFLOW="$(workflow_id "$DEST/workflow.json")"

SWITCH=0
if [[ -n "$INSTALLED_WORKFLOW" ]] && [[ "$INSTALLED_WORKFLOW" != "$NEW_WORKFLOW" ]]; then
    SWITCH=1
    echo
    echo "$AGENT_ROOT/ follows the '$INSTALLED_WORKFLOW' workflow, not '$NEW_WORKFLOW'."
    echo "Switching replaces it completely:"
    echo "  - $AGENT_ROOT/ is backed up, then written from scratch"
    echo "  - project.md, token-mapping.json and any working memory are dropped"
    echo "  - the 'onboarding' skill has to run again afterwards"
    agent_root_is_dirty && echo "  - $AGENT_ROOT/ has uncommitted changes: the backup is their only copy"

    read -r -p "switch to '$NEW_WORKFLOW'? [y/N]: " reply
    [[ "$reply" == [yY]* ]] || { echo "aborted"; exit 1; }
fi

# ------------------------------------------------------- protect local content

# A refresh keeps what belongs to the repository: project.md is the onboarding
# result and is never replaced, and current-feature.md is only replaced while it
# still is the untouched skeleton — once a feature is in flight it is working
# memory.
#
# A switch keeps nothing: those answers describe the workflow being replaced.
PRESERVE=()
if [[ $SWITCH -eq 0 ]]; then
    [[ -f "$DEST/project.md" ]] && PRESERVE+=("project.md")
    if [[ -f "$DEST/context/current-feature.md" ]] \
       && ! cmp -s "$DEST/context/current-feature.md" "$PAYLOAD/context/current-feature.md"; then
        PRESERVE+=("context/current-feature.md")
    fi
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

if [[ ${#OVERWRITES[@]} -gt 0 ]]; then
    echo "The following files in $AGENT_ROOT/ will be replaced:"
    printf '  %s\n' "${OVERWRITES[@]}"
    agent_root_is_dirty && echo "  ($AGENT_ROOT/ has uncommitted changes: the backup is their only copy)"

    read -r -p "continue? [y/N]: " reply
    [[ "$reply" == [yY]* ]] || { echo "aborted"; exit 1; }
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

# Everything above this line only read the target, so aborting at a prompt left it
# untouched; the first write happens here.
#
# One backup, covering both reasons the agent root changes — a refresh replacing
# individual files, and a switch replacing the whole directory. Both were
# confirmed at a prompt above, and a fresh install has nothing to back up.
if [[ ${#OVERWRITES[@]} -gt 0 ]] || [[ $SWITCH -eq 1 ]]; then
    BACKUP="$DEST.bak.$(date +%Y%m%d-%H%M%S)"
    cp -R "$DEST" "$BACKUP"
    echo "backup: ${BACKUP#"$TARGET"/}"
fi

# A switch starts from an empty agent root: nothing of the previous workflow may
# survive as a leftover the agent would still read. The backup above is what makes
# the removal safe, and this is the only place where this script deletes anything.
if [[ $SWITCH -eq 1 ]]; then
    rm -rf "$DEST"
fi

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
#
# A switch removed both the mapping and the agent root together, so this block
# is skipped by construction — which is what has to happen: another workflow's
# token-mapping.json knows nothing about {{TICKET_SYSTEM}} and would resolve it
# to a wrong value instead of leaving it for the `onboarding` skill.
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

