# Command dispatch for dot.
# Each dot/commands/<name>.sh defines cmd_<name> (dashes replaced with _)
# and cmd_<name>_usage.

DOT_COMMAND_SUMMARIES=(
    "init|Install and configure components on this machine"
    "update|Pull repository updates and update components"
    "doctor|Check installed tools, links, and settings"
    "stow|Link home/ into ~ with GNU Stow"
    "components|List registered components and their metadata"
    "benchmark-shell|Measure Fish interactive login startup time"
    "edit|Open the dotfiles repository in \$EDITOR"
    "help|Show help for dot or a specific command"
)

__command_function() {
    [[ "$1" =~ ^[a-z][a-z-]*$ && "$1" != *-usage ]] || return 1
    local command_function="cmd_${1//-/_}"
    declare -F "$command_function" >/dev/null || return 1
    printf '%s\n' "$command_function"
}

dot_main() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --version)
                printf '%s %s\n' "$SCRIPT_NAME" "$DOT_VERSION"
                return 0
                ;;
            -h|--help)
                cmd_help
                return 0
                ;;
            *)
                break
                ;;
        esac
    done

    local command_name="${1:-help}"
    shift || true

    local command_function
    if ! command_function="$(__command_function "$command_name")"; then
        __print_error "Unknown command: ${command_name}"
        __print_info "Run '${SCRIPT_NAME} help' for usage information"
        return 1
    fi

    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
        cmd_help "$command_name"
        return 0
    fi

    "$command_function" "$@"
}
