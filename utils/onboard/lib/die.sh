# ---- utils/onboard/lib/die.sh ----
# No shebang needed because this will be sourced into your main runtime.
#
# Prints an error message to stderr and exits the script with a failure code.

die() {
    # Print the error message to stderr with a bold red 'ERROR' label
    echo -e "\033[1;31mERROR:\033[0m $*" >&2
    
    # Exit the script execution with a failure code
    exit 1
}