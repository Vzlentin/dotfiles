# Color theme sync: theme-sync copies the Ghostty theme files into Herdr, Neovim,
# Windows Terminal (WSL), and Rex (macOS).

__define_component theme all optional no "Color theme sync"

DOT_THEME_SYNC="${HOME_DIR}/.local/bin/theme-sync"

component_theme_install() {
    if ! __command_exists node; then
        __print_info "node not found; skipping theme sync"
        return 0
    fi
    "$DOT_THEME_SYNC"
}

component_theme_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init" "node is available for theme-sync" __command_exists node
}
