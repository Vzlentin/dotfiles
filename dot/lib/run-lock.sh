# PID-based run lock using atomic mkdir (portable to macOS and Linux).

DOT_RUN_LOCK_DIR="${DOT_RUN_LOCK_DIR:-${XDG_STATE_HOME:-${HOME}/.local/state}/dot/run.lock}"

__acquire_run_lock() {
    mkdir -p "$(dirname "$DOT_RUN_LOCK_DIR")"

    if ! mkdir "$DOT_RUN_LOCK_DIR" 2>/dev/null; then
        local holder
        holder="$(cat "${DOT_RUN_LOCK_DIR}/pid" 2>/dev/null || true)"
        if [[ "$holder" == "$$" ]]; then
            trap __release_run_lock EXIT
            return 0
        fi
        if [[ -z "$holder" ]] || kill -0 "$holder" 2>/dev/null; then
            __print_error "Another dot run holds the lock (pid ${holder:-unknown}): ${DOT_RUN_LOCK_DIR}"
            __print_info "If no dot run is active, remove that directory and retry"
            return 1
        fi
        __print_warning "Removing stale dot run lock left by pid ${holder}"
        rm -rf "$DOT_RUN_LOCK_DIR"
        if ! mkdir "$DOT_RUN_LOCK_DIR" 2>/dev/null; then
            __print_error "Another dot run acquired the lock: ${DOT_RUN_LOCK_DIR}"
            return 1
        fi
    fi

    printf '%s\n' "$$" > "${DOT_RUN_LOCK_DIR}/pid"
    trap __release_run_lock EXIT
}

__release_run_lock() {
    if [[ "$(cat "${DOT_RUN_LOCK_DIR}/pid" 2>/dev/null || true)" == "$$" ]]; then
        rm -rf "$DOT_RUN_LOCK_DIR"
    fi
}
