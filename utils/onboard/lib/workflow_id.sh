# ---- utils/onboard/lib/workflow_id.sh ----
# No shebang needed because this will be sourced into your main runtime.

# Extract the workflow ID from the specified workflow.json file.
# Usage: workflow_id WORKFLOW_JSON_FILE

workflow_id() { 
    sed -n 's/.*"workflow"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1";     
}