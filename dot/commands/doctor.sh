# dot doctor: run health checks across selected components.

cmd_doctor_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} doctor [--minimal] [--only LIST] [--skip LIST]

Run checks for each selected component and report any missing tools, broken
links, or drifted settings.

OPTIONS:
    --minimal       Check only minimal components
    --only LIST     Check only these components (comma-separated)
    --skip LIST     Skip these components (comma-separated)
EOF
}

cmd_doctor() {
    DOT_OPTION_ONLY=""
    DOT_OPTION_SKIP=""
    DOT_MINIMAL=false
    DOT_DRY_RUN=false

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --dry-run)
                __print_error "Option --dry-run is not supported for doctor"
                return 1
                ;;
        esac
        __parse_component_option "$@" || return 1
        if (( DOT_OPTION_SHIFT > 0 )); then
            shift "$DOT_OPTION_SHIFT"
            continue
        fi
        __print_error "Unknown doctor option: $1"
        __print_info "Run '${SCRIPT_NAME} doctor --help' for usage"
        return 1
    done

    __select_components "$DOT_OPTION_ONLY" "$DOT_OPTION_SKIP" || return 1

    __print_header "Checking dotfiles (${DOT_OS}, ${DOT_PKG_MGR})"
    __run_component_phase check
}
