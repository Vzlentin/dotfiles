# Orda CLI built from GitHub with Cargo when available.

__define_component orda all optional no "Orda"

ORDA_REPO_URL="https://github.com/Vzlentin/orda"

__install_or_update_orda() {
    local mode="${1:-install}"
    if ! __command_exists cargo; then
        __print_warning "cargo not found; skipping orda"
        return 0
    fi

    if [[ "$mode" != "update" ]] && __command_exists orda; then
        __print_success "orda is installed"
        return 0
    fi

    __print_info "Installing orda from ${ORDA_REPO_URL} (branch main)..."
    if cargo install --git "$ORDA_REPO_URL" --branch main --locked orda; then
        hash -r
        __print_success "orda installed"
    else
        __print_error "Failed to install orda"
        return 1
    fi
}

component_orda_install() {
    __install_or_update_orda install
}

component_orda_update() {
    __install_or_update_orda update
}

component_orda_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only orda" "orda is installed" __command_exists orda
}
