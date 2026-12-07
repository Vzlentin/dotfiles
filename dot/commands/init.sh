# dot init: install and configure components on this machine.

cmd_init_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} init [--minimal] [--only LIST] [--skip LIST] [--dry-run]

Install and configure components in registry order ('${SCRIPT_NAME} components').

OPTIONS:
    --minimal       Run only minimal components (core packages, stow, fish)
    --only LIST     Run only these components (comma-separated)
    --skip LIST     Skip these components (comma-separated)
    --dry-run       Print the plan without making changes
EOF
}

cmd_init() {
    DOT_OPTION_ONLY=""
    DOT_OPTION_SKIP=""
    DOT_MINIMAL=false
    DOT_DRY_RUN=false

    while [[ $# -gt 0 ]]; do
        __parse_component_option "$@" || return 1
        if (( DOT_OPTION_SHIFT > 0 )); then
            shift "$DOT_OPTION_SHIFT"
            continue
        fi
        __print_error "Unknown init option: $1"
        __print_info "Run '${SCRIPT_NAME} init --help' for usage"
        return 1
    done

    __select_components "$DOT_OPTION_ONLY" "$DOT_OPTION_SKIP" || return 1

    if [[ "$DOT_DRY_RUN" == true ]]; then
        __print_header "Initializing dotfiles (dry run)"
    else
        __acquire_run_lock || return 1
        __print_header "Initializing dotfiles"
    fi

    if ! __run_component_phase install; then
        __print_header "Init stopped at a failed required component"
        return 1
    fi

    if [[ "$DOT_DRY_RUN" == true ]]; then
        __print_header "Dry run complete (nothing changed)"
    else
        __print_header "Initialization complete"
    fi
}
