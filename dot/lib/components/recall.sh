# recall, with its hooks in Pi, Claude Code and Antigravity.

__define_component recall all optional no "recall"

RECALL_REPO="https://github.com/Vzlentin/recall"

__install_recall_hooks() {
    local status=0
    if __command_exists claude; then
        claude plugin install recall --marketplace Vzlentin/recall || status=1
    fi
    if __command_exists pi; then
        pi install "$RECALL_REPO" || status=1
    fi
    if __command_exists agy; then
        agy plugin install "${RECALL_REPO}/tree/main/hooks/agy" || status=1
    fi
    return "$status"
}

component_recall_install() {
    if ! __command_exists uv; then
        __print_warning "uv not found; skipping recall"
        return 1
    fi
    UV_TOOL_BIN_DIR="${HOME}/.local/bin" uv tool install "git+${RECALL_REPO}" || return 1
    __install_recall_hooks
}

component_recall_update() {
    component_recall_install || return 1
    UV_TOOL_BIN_DIR="${HOME}/.local/bin" uv tool upgrade recall
}

component_recall_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only recall" "recall is installed" __command_exists recall
}
