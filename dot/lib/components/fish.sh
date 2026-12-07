# Fish shell registration in /etc/shells and default login shell setup.

__define_component fish all optional yes "Fish shell"

__user_login_shell() {
    local user login_shell=""
    user="$(id -un)"
    if [[ "$DOT_OS" == "darwin" ]] && __command_exists dscl; then
        login_shell="$(dscl . -read "/Users/${user}" UserShell 2>/dev/null | awk '{print $2}')"
    elif __command_exists getent; then
        login_shell="$(getent passwd "$user" 2>/dev/null | cut -d: -f7)"
    fi
    printf '%s\n' "${login_shell:-${SHELL:-}}"
}

__fish_is_default_shell() {
    local fish_path login_shell fish_real shell_real
    fish_path="$(command -v fish)" || return 1
    login_shell="$(__user_login_shell)"
    [[ -n "$login_shell" ]] || return 1

    fish_real="$(__canonical_path "$fish_path" 2>/dev/null || printf '%s\n' "$fish_path")"
    shell_real="$(__canonical_path "$login_shell" 2>/dev/null || printf '%s\n' "$login_shell")"
    [[ "$shell_real" == "$fish_real" ]]
}

__is_interactive_session() {
    [[ -t 0 && "${DOT_HEADLESS:-false}" != "true" ]]
}

component_fish_install() {
    if ! __command_exists fish; then
        __print_warning "Fish shell is not installed (run: ${SCRIPT_NAME} init --only packages)"
        return 1
    fi

    local fish_path
    fish_path="$(command -v fish)"

    if ! grep -Fqx -- "$fish_path" /etc/shells 2>/dev/null; then
        if [[ "$(id -u)" -eq 0 ]]; then
            printf '%s\n' "$fish_path" >> /etc/shells
            __print_success "Added ${fish_path} to /etc/shells"
        elif sudo -n true 2>/dev/null; then
            printf '%s\n' "$fish_path" | sudo -n tee -a /etc/shells >/dev/null
            __print_success "Added ${fish_path} to /etc/shells"
        elif __is_interactive_session; then
            __print_info "Adding ${fish_path} to /etc/shells..."
            printf '%s\n' "$fish_path" | sudo tee -a /etc/shells >/dev/null || return 1
            __print_success "Added ${fish_path} to /etc/shells"
        else
            __print_warning "Cannot update /etc/shells non-interactively; run: echo '${fish_path}' | sudo tee -a /etc/shells"
            return 0
        fi
    fi

    if __fish_is_default_shell; then
        __print_success "Fish is already the default login shell"
        return 0
    fi

    local user
    user="$(id -un)"
    if [[ "$(id -u)" -eq 0 ]]; then
        chsh -s "$fish_path" "$user" || return 1
        __print_success "Default login shell changed to Fish"
    elif sudo -n true 2>/dev/null; then
        sudo -n chsh -s "$fish_path" "$user" || return 1
        __print_success "Default login shell changed to Fish"
    elif __is_interactive_session; then
        __print_info "Setting Fish as default login shell..."
        if [[ "$DOT_OS" == "linux" ]]; then
            sudo chsh -s "$fish_path" "$user" || return 1
        else
            chsh -s "$fish_path" || return 1
        fi
        __print_success "Default login shell changed to Fish (log out and back in to take effect)"
    else
        __print_warning "Cannot run chsh non-interactively; run: chsh -s '${fish_path}'"
    fi
}

component_fish_check() {
    __doctor_check --hint "run: ${SCRIPT_NAME} init --only packages" "Fish is installed" __command_exists fish || return 1
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only fish" "Fish is the default login shell" __fish_is_default_shell
}
