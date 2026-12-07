# dot update: pull the repo and update selected components.

cmd_update_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} update [--minimal] [--only LIST] [--skip LIST] [--dry-run] [--no-pull]

Pull the dotfiles repository with fast-forward only, then run each component's
update step (falling back to install when no update step is defined).
If the pull changes dot/, dot re-execs itself with the new code.

OPTIONS:
    --minimal       Update only minimal components
    --only LIST     Update only these components (comma-separated)
    --skip LIST     Skip these components (comma-separated)
    --dry-run       Print the plan without pulling or making changes
    --no-pull       Skip git pull
EOF
}

cmd_update() {
    DOT_OPTION_ONLY=""
    DOT_OPTION_SKIP=""
    DOT_MINIMAL=false
    DOT_DRY_RUN=false
    local pull=true
    local original_args=("$@")

    while [[ $# -gt 0 ]]; do
        __parse_component_option "$@" || return 1
        if (( DOT_OPTION_SHIFT > 0 )); then
            shift "$DOT_OPTION_SHIFT"
            continue
        fi
        case "$1" in
            --no-pull)
                pull=false
                shift
                ;;
            *)
                __print_error "Unknown update option: $1"
                __print_info "Run '${SCRIPT_NAME} update --help' for usage"
                return 1
                ;;
        esac
    done

    __select_components "$DOT_OPTION_ONLY" "$DOT_OPTION_SKIP" || return 1

    if [[ "$DOT_DRY_RUN" == true ]]; then
        __print_header "Updating dotfiles (dry run)"
        if [[ "$pull" == true ]]; then
            __print_info "Would run: git -C ${DOTFILES_DIR} pull --ff-only"
        fi
    else
        __acquire_run_lock || return 1
        __print_header "Updating dotfiles"
        if [[ "$pull" == true ]]; then
            __pull_dotfiles_and_restart ${original_args[@]+"${original_args[@]}"} || return 1
        fi
    fi

    if ! __run_component_phase update; then
        __print_header "Update stopped at a failed required component"
        return 1
    fi

    if [[ "$DOT_DRY_RUN" == true ]]; then
        __print_header "Dry run complete (nothing changed)"
    else
        __print_header "Update complete"
    fi
}

__pull_dotfiles_and_restart() {
    local dirty
    dirty="$(git -C "$DOTFILES_DIR" status --porcelain 2>/dev/null || true)"
    if [[ -n "$dirty" ]]; then
        __print_warning "Repository has uncommitted changes; skipping git pull"
        return 0
    fi

    local head_before head_after
    head_before="$(git -C "$DOTFILES_DIR" rev-parse HEAD)" || return 1

    __print_info "Pulling latest changes..."
    if ! git -C "$DOTFILES_DIR" pull --ff-only; then
        __print_error "Failed to pull dotfiles repository (git pull --ff-only)"
        return 1
    fi
    __print_success "Repository up to date"

    head_after="$(git -C "$DOTFILES_DIR" rev-parse HEAD)" || return 1
    if [[ "$head_before" != "$head_after" ]] \
        && ! git -C "$DOTFILES_DIR" diff --quiet "$head_before" "$head_after" -- dot; then
        __print_info "Pull updated dot/; restarting with the new version..."
        exec "${DOT_ROOT}/bin/dot" update --no-pull "$@"
    fi
}
