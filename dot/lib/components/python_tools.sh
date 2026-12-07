# Python CLI tools managed with uv.

__define_component python_tools all optional no "Python tools (ruff)"

component_python_tools_install() {
    if ! __command_exists uv; then
        __print_warning "uv not found; skipping Python tools"
        return 1
    fi

    if __command_exists ruff; then
        __print_success "ruff is installed ($(ruff --version))"
        return 0
    fi

    __print_info "Installing ruff via uv..."
    mkdir -p "${HOME}/.local/bin"
    if UV_TOOL_BIN_DIR="${HOME}/.local/bin" uv tool install ruff; then
        hash -r
        __print_success "ruff installed"
    else
        __print_error "Failed to install ruff"
        return 1
    fi
}

component_python_tools_update() {
    if ! __command_exists uv; then
        __print_warning "uv not found; skipping Python tools update"
        return 1
    fi

    mkdir -p "${HOME}/.local/bin"
    if __command_exists ruff; then
        __print_info "Upgrading ruff via uv..."
        if UV_TOOL_BIN_DIR="${HOME}/.local/bin" uv tool upgrade ruff; then
            __print_success "ruff upgraded"
        else
            __print_warning "Failed to upgrade ruff"
            return 1
        fi
    else
        component_python_tools_install
    fi
}

component_python_tools_check() {
    __doctor_check --warn --hint "install uv via packages or linux_extras" "uv is installed" __command_exists uv
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only python_tools" "ruff is installed" __command_exists ruff
}
