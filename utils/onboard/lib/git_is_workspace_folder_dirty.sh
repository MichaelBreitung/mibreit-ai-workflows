# ---- utils/onboard/lib/git_is_workspace_folder_dirty.sh ----
# No shebang needed because this will be sourced into your main runtime.

# Determine if the specified folder in the workspace has uncommitted changes.
# Usage: git_is_workspace_folder_dirty WORKSPACE FOLDER

git_is_workspace_folder_dirty() {
    # Define a clean, local interface for your inputs
    local workspace="$1"
    local folder="$2"

    # Execute the logic using the local variables
    [[ -d "$workspace/.git" ]] || return 1
    [[ -n "$(git -C "$workspace" status --porcelain -- "$folder" 2>/dev/null || true)" ]]
}