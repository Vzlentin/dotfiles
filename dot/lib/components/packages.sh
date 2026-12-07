# System packages: Homebrew on macOS, apt on Debian/Ubuntu/WSL.

__define_component packages all required yes "System packages"

DOT_BREW_MINIMAL_FORMULAS=(
    bat
    coreutils
    fish
    git
    jq
    neovim
    ripgrep
    stow
)

__run_as_root() {
    if [[ "$(id -u)" -eq 0 ]]; then
        "$@"
    else
        sudo "$@"
    fi
}

__install_brew_packages() {
    if ! __command_exists brew; then
        __print_error "Homebrew is required on macOS: https://brew.sh"
        return 1
    fi

    if [[ "$DOT_MINIMAL" == true ]]; then
        local installed missing=() pkg
        installed="$(brew list --formula 2>/dev/null || true)"
        for pkg in "${DOT_BREW_MINIMAL_FORMULAS[@]}"; do
            if ! __list_contains "$pkg" "$installed"; then
                missing+=("$pkg")
            fi
        done
        if [[ ${#missing[@]} -eq 0 ]]; then
            __print_success "Minimal Homebrew formulas are installed"
            return 0
        fi
        __print_info "Installing minimal Homebrew formulas: ${missing[*]}"
        brew install "${missing[@]}" || return 1
        __print_success "Minimal Homebrew formulas installed"
        return 0
    fi

    local brewfile="${PACKAGES_DIR}/Brewfile"
    if [[ ! -f "$brewfile" ]]; then
        __print_error "Brewfile not found: ${brewfile}"
        return 1
    fi
    __print_info "Installing Homebrew packages from ${brewfile}..."
    brew bundle --file="$brewfile" || return 1
    __print_success "Homebrew packages are up to date"
}

__update_brew_packages() {
    if ! __command_exists brew; then
        __print_error "Homebrew is required on macOS: https://brew.sh"
        return 1
    fi
    __try "Homebrew update" brew update || true
    __install_brew_packages || return 1
    if [[ "$DOT_MINIMAL" == true ]]; then
        __try "Homebrew upgrade" brew upgrade "${DOT_BREW_MINIMAL_FORMULAS[@]}" || true
    else
        __try "Homebrew upgrade" brew upgrade || true
    fi
}

__ensure_debian_shims() {
    if ! __command_exists bat && __command_exists batcat; then
        mkdir -p "${HOME}/.local/bin"
        ln -sfn "$(command -v batcat)" "${HOME}/.local/bin/bat"
        __print_success "Linked ~/.local/bin/bat -> batcat"
    fi
    if ! __command_exists fd && __command_exists fdfind; then
        mkdir -p "${HOME}/.local/bin"
        ln -sfn "$(command -v fdfind)" "${HOME}/.local/bin/fd"
        __print_success "Linked ~/.local/bin/fd -> fdfind"
    fi
}

__install_apt_packages() {
    local apt_file="${PACKAGES_DIR}/apt"
    if [[ ! -f "$apt_file" ]]; then
        __print_error "apt package list not found: ${apt_file}"
        return 1
    fi

    local wanted=() line
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%%#*}"
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"
        [[ -z "$line" ]] && continue
        wanted+=("$line")
    done < "$apt_file"

    if [[ "$DOT_MINIMAL" == true ]]; then
        if ! __command_exists nvim; then
            wanted+=(neovim)
        fi
    else
        wanted+=(gcc libc6-dev)
    fi

    local missing=() pkg status
    for pkg in ${wanted[@]+"${wanted[@]}"}; do
        status="$(dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null || true)"
        if [[ "$status" != "install ok installed" ]]; then
            missing+=("$pkg")
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        __print_info "Installing apt packages: ${missing[*]}"
        __run_as_root apt-get update || return 1
        __run_as_root apt-get install -y "${missing[@]}" || return 1
        __print_success "apt packages installed"
    else
        __print_success "All apt packages are already installed"
    fi

    __ensure_debian_shims
}

__update_apt_packages() {
    __install_apt_packages || return 1
    __try "apt-get update" __run_as_root apt-get update || true
    __try "apt-get upgrade" __run_as_root apt-get upgrade -y || true
}

component_packages_install() {
    case "$DOT_PKG_MGR" in
        brew) __install_brew_packages ;;
        apt) __install_apt_packages ;;
        *)
            __print_error "Unsupported package manager for OS '${DOT_OS}' (expected brew or apt)"
            return 1
            ;;
    esac
}

component_packages_update() {
    case "$DOT_PKG_MGR" in
        brew) __update_brew_packages ;;
        apt) __update_apt_packages ;;
        *)
            __print_error "Unsupported package manager for OS '${DOT_OS}' (expected brew or apt)"
            return 1
            ;;
    esac
}

component_packages_check() {
    local status=0
    case "$DOT_PKG_MGR" in
        brew)
            __doctor_check --hint "install from https://brew.sh" "Homebrew is installed" __command_exists brew || status=1
            ;;
        apt)
            __doctor_check "apt-get is available" __command_exists apt-get || status=1
            ;;
    esac

    local tool
    for tool in git rg jq bat stow fish; do
        __doctor_check --hint "run: ${SCRIPT_NAME} init --only packages" "${tool} is on PATH" __command_exists "$tool" || status=1
    done
    return "$status"
}
