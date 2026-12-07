# dot help: show top-level usage or a specific command's help.

cmd_help_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} help [COMMAND]

Show usage for ${SCRIPT_NAME} or for a specific command.
EOF
}

cmd_help() {
    if [[ $# -gt 0 ]]; then
        local target="$1"
        local command_function
        if ! command_function="$(__command_function "$target")"; then
            __print_error "Unknown command: ${target}"
            return 1
        fi
        if declare -F "${command_function}_usage" >/dev/null; then
            "${command_function}_usage"
        else
            printf 'No detailed help available for %s\n' "$target"
        fi
        return 0
    fi

    cat << EOF
USAGE:
    ${SCRIPT_NAME} <COMMAND> [OPTIONS]

COMMANDS:
EOF
    local entry name desc
    for entry in "${DOT_COMMAND_SUMMARIES[@]}"; do
        name="${entry%%|*}"
        desc="${entry#*|}"
        printf '    %-18s %s\n' "$name" "$desc"
    done
    cat << EOF

GLOBAL OPTIONS:
    -h, --help         Show this help message
    --version          Print dot version

Run '${SCRIPT_NAME} <COMMAND> --help' for command options.
EOF
}
