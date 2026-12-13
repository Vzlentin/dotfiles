# Linux user-space binaries installed into ~/.local/bin and ~/.local/share:
# Neovim (>= 0.12), tree-sitter CLI, Node 22, Starship, and uv.

__define_component linux_extras linux optional no "Linux extra binaries (Neovim, Tree-sitter, Node, Starship, uv)"

# Print the native Linux path for a command, ignoring Windows binaries on WSL.
__linux_command_path() {
    local cmd_path
    cmd_path="$(command -v "$1" 2>/dev/null)" || return 1
    if [[ "$DOT_IS_WSL" == true && "$cmd_path" == /mnt/* ]]; then
        return 1
    fi
    printf '%s\n' "$cmd_path"
}

__linux_neovim_ready() {
    local nvim_bin
    nvim_bin="$(__linux_command_path nvim)" || return 1
    "$nvim_bin" --clean --headless -c 'if has("nvim-0.12") | qa | else | cq | endif' >/dev/null 2>&1
}

__linux_neovim_version() {
    local nvim_bin
    nvim_bin="$(__linux_command_path nvim)" || return 1
    "$nvim_bin" --version 2>/dev/null | awk 'NR==1 { print $2 }'
}

__linux_neovim_latest_tag() {
    local effective_url tag
    effective_url="$(curl --fail --location --silent --show-error --head \
        --connect-timeout 15 --max-time 30 \
        -o /dev/null -w '%{url_effective}' \
        "https://github.com/neovim/neovim/releases/latest")" || return 1
    tag="${effective_url##*/}"
    [[ "$tag" == v* ]] || return 1
    printf '%s\n' "$tag"
}

__install_linux_neovim() {
    local mode="${1:-install}"
    if [[ "$mode" == "update" ]]; then
        if __linux_neovim_ready; then
            local current_version latest_tag
            current_version="$(__linux_neovim_version)"
            if latest_tag="$(__linux_neovim_latest_tag)"; then
                if [[ "$current_version" == "$latest_tag" ]]; then
                    __print_success "Neovim is up to date (${current_version})"
                    return 0
                fi
                __print_info "Updating Neovim (${current_version} -> ${latest_tag})..."
            else
                __print_warning "Could not check latest Neovim release; keeping ${current_version}"
                return 0
            fi
        fi
    elif __linux_neovim_ready; then
        __print_success "Neovim (>= 0.12) is installed"
        return 0
    fi

    local arch
    case "$(uname -m)" in
        x86_64) arch="x86_64" ;;
        aarch64|arm64) arch="arm64" ;;
        *)
            __print_error "Unsupported Neovim architecture: $(uname -m)"
            return 1
            ;;
    esac

    __print_info "Downloading Neovim (${arch}) from GitHub..."
    (
        work_dir="$(mktemp -d)" || exit 1
        neovim_home="${XDG_DATA_HOME}/neovim"
        stage_dir="${neovim_home}.new.$$"
        backup_dir="${neovim_home}.old.$$"
        trap 'rm -rf "${work_dir:-}" "${stage_dir:-}"' EXIT HUP INT TERM

        __download_url "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${arch}.tar.gz" \
            "${work_dir}/nvim.tar.gz" || exit 1

        mkdir -p "$(dirname "$neovim_home")" "${HOME}/.local/bin" "$stage_dir"
        tar -xzf "${work_dir}/nvim.tar.gz" -C "$stage_dir" --strip-components=1 || exit 1
        "${stage_dir}/bin/nvim" --version >/dev/null || exit 1

        if [[ -e "$neovim_home" ]]; then
            mv "$neovim_home" "$backup_dir" || exit 1
        fi
        if ! mv "$stage_dir" "$neovim_home"; then
            [[ -e "$backup_dir" ]] && mv "$backup_dir" "$neovim_home"
            exit 1
        fi
        rm -rf "$backup_dir"
        ln -sfn "${neovim_home}/bin/nvim" "${HOME}/.local/bin/nvim"
    ) || {
        __print_error "Failed to install Neovim"
        return 1
    }

    hash -r
    __print_success "Neovim installed ($("${HOME}/.local/bin/nvim" --version | head -n 1))"
}

__linux_tree_sitter_ready() {
    local ts_bin
    ts_bin="$(__linux_command_path tree-sitter)" || return 1
    "$ts_bin" --version >/dev/null 2>&1
}

__install_linux_tree_sitter() {
    if __linux_tree_sitter_ready; then
        __print_success "tree-sitter CLI is installed"
        return 0
    fi

    local arch
    case "$(uname -m)" in
        x86_64) arch="x64" ;;
        aarch64|arm64) arch="arm64" ;;
        *)
            __print_error "Unsupported tree-sitter architecture: $(uname -m)"
            return 1
            ;;
    esac

    __print_info "Downloading tree-sitter CLI (${arch}) from GitHub..."
    (
        work_dir="$(mktemp -d)" || exit 1
        trap 'rm -rf "${work_dir:-}"' EXIT HUP INT TERM

        __download_url "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-${arch}.gz" \
            "${work_dir}/tree-sitter.gz" || exit 1
        gzip -dc "${work_dir}/tree-sitter.gz" > "${work_dir}/tree-sitter" || exit 1
        chmod 755 "${work_dir}/tree-sitter"

        if ! "${work_dir}/tree-sitter" --version >/dev/null 2>&1; then
            __print_warning "Prebuilt tree-sitter binary is incompatible with system glibc; falling back to Cargo"
            cargo_bin="${CARGO_HOME:-${HOME}/.cargo}/bin"
            if [[ ! -x "${cargo_bin}/cargo" ]]; then
                __print_info "Installing minimal Rust toolchain..."
                __run_remote_installer "https://sh.rustup.rs" sh -y --profile minimal --no-modify-path || exit 1
            fi
            __print_info "Building tree-sitter-cli with Cargo..."
            "${cargo_bin}/cargo" install --locked --root "${work_dir}/cargo" tree-sitter-cli || exit 1
            mv -f "${work_dir}/cargo/bin/tree-sitter" "${work_dir}/tree-sitter"
            "${work_dir}/tree-sitter" --version >/dev/null || exit 1
        fi

        mkdir -p "${HOME}/.local/bin"
        mv -f "${work_dir}/tree-sitter" "${HOME}/.local/bin/tree-sitter"
    ) || {
        __print_error "Failed to install tree-sitter CLI"
        return 1
    }

    hash -r
    __print_success "tree-sitter CLI installed"
}

__linux_node_ready() {
    local node_bin npm_bin
    node_bin="$(__linux_command_path node)" || return 1
    npm_bin="$(__linux_command_path npm)" || return 1
    [[ -x "$npm_bin" ]] || return 1
    "$node_bin" -e 'const [m, n] = process.versions.node.split(".").map(Number); process.exit(m > 22 || (m === 22 && n >= 20) ? 0 : 1)' >/dev/null 2>&1
}

__install_linux_node() {
    if __linux_node_ready; then
        __print_success "Node 22+ is installed ($(node --version))"
        return 0
    fi

    local arch
    case "$(uname -m)" in
        x86_64) arch="x64" ;;
        aarch64|arm64) arch="arm64" ;;
        *)
            __print_error "Unsupported Node architecture: $(uname -m)"
            return 1
            ;;
    esac

    __print_info "Downloading Node 22 (${arch})..."
    (
        work_dir="$(mktemp -d)" || exit 1
        node_home="${XDG_DATA_HOME}/node"
        stage_dir="${node_home}.new.$$"
        backup_dir="${node_home}.old.$$"
        trap 'rm -rf "${work_dir:-}" "${stage_dir:-}"' EXIT HUP INT TERM

        node_url="https://nodejs.org/dist/latest-v22.x"
        __download_url "${node_url}/SHASUMS256.txt" "${work_dir}/SHASUMS256.txt" || exit 1
        node_archive="$(awk -v arch="$arch" '$2 ~ ("-linux-" arch "\\.tar\\.xz$") { print $2; exit }' "${work_dir}/SHASUMS256.txt")"
        if [[ -z "$node_archive" ]]; then
            __print_error "Could not locate Node 22 archive for ${arch}"
            exit 1
        fi

        __download_url "${node_url}/${node_archive}" "${work_dir}/${node_archive}" || exit 1
        (cd "$work_dir" && grep "  ${node_archive}\$" SHASUMS256.txt | sha256sum -c -) || exit 1

        mkdir -p "$(dirname "$node_home")" "${HOME}/.local/bin" "$stage_dir"
        tar -xJf "${work_dir}/${node_archive}" -C "$stage_dir" --strip-components=1 || exit 1

        if [[ -e "$node_home" ]]; then
            mv "$node_home" "$backup_dir" || exit 1
        fi
        if ! mv "$stage_dir" "$node_home"; then
            [[ -e "$backup_dir" ]] && mv "$backup_dir" "$node_home"
            exit 1
        fi
        rm -rf "$backup_dir"

        for tool in node npm npx; do
            ln -sfn "${node_home}/bin/${tool}" "${HOME}/.local/bin/${tool}"
        done
    ) || {
        __print_error "Failed to install Node 22"
        return 1
    }

    hash -r
    __print_success "Node installed ($(node --version))"
}

__install_linux_starship() {
    if __linux_command_path starship >/dev/null; then
        __print_success "Starship is installed"
        return 0
    fi

    __print_info "Installing Starship into ~/.local/bin..."
    mkdir -p "${HOME}/.local/bin"
    if __run_remote_installer "https://starship.rs/install.sh" sh --yes --bin-dir "${HOME}/.local/bin"; then
        hash -r
        __print_success "Starship installed"
    else
        __print_error "Failed to install Starship"
        return 1
    fi
}

__install_linux_uv() {
    if __linux_command_path uv >/dev/null; then
        __print_success "uv is installed"
        return 0
    fi

    __print_info "Installing uv into ~/.local/bin..."
    mkdir -p "${HOME}/.local/bin"
    if UV_INSTALL_DIR="${HOME}/.local/bin" UV_NO_MODIFY_PATH=1 \
        __run_remote_installer "https://astral.sh/uv/install.sh" sh; then
        hash -r
        __print_success "uv installed"
    else
        __print_error "Failed to install uv"
        return 1
    fi
}

component_linux_extras_install() {
    local status=0
    __try "Node 22 install" __install_linux_node || status=1
    __try "Neovim install" __install_linux_neovim || status=1
    __try "tree-sitter CLI install" __install_linux_tree_sitter || status=1
    __try "Starship install" __install_linux_starship || status=1
    __try "uv install" __install_linux_uv || status=1
    return "$status"
}

component_linux_extras_update() {
    local status=0
    __try "Node 22 install" __install_linux_node || status=1
    __try "Neovim update" __install_linux_neovim update || status=1
    __try "tree-sitter CLI install" __install_linux_tree_sitter || status=1
    __try "Starship install" __install_linux_starship || status=1
    __try "uv install" __install_linux_uv || status=1
    if __linux_command_path uv >/dev/null; then
        __try "uv self update" uv self update || true
    fi
    return "$status"
}

component_linux_extras_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only linux_extras" "Neovim (>= 0.12) is installed" __linux_neovim_ready
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only linux_extras" "tree-sitter CLI is installed" __linux_tree_sitter_ready
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only linux_extras" "Node 22+ is installed natively" __linux_node_ready
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only linux_extras" "Starship is installed" __linux_command_path starship
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only linux_extras" "uv is installed" __linux_command_path uv
}
