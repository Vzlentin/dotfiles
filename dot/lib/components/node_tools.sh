# Node.js ecosystem tools: skill lockfile dependencies, pele, pnpm, bun, and Vite+ (vp).

__define_component node_tools all optional no "Node tools (skill deps, Pele, pnpm, bun, Vite+)"

__install_skill_npm_deps() {
    [[ -d "${HOME_DIR}/.agents" ]] || return 0

    local lockfile package_dir installed
    while IFS= read -r lockfile; do
        [[ -z "$lockfile" ]] && continue
        package_dir="$(dirname "$lockfile")"
        [[ -f "${package_dir}/package.json" ]] || continue

        installed="${package_dir}/node_modules/.package-lock.json"
        if [[ "$installed" -nt "$lockfile" && "$installed" -nt "${package_dir}/package.json" ]]; then
            __print_success "Dependencies up to date: ${package_dir#"${DOTFILES_DIR}/"}"
            continue
        fi

        __print_info "Installing npm dependencies: ${package_dir#"${DOTFILES_DIR}/"}"
        npm_config_progress=false npm_config_audit=false npm_config_fund=false \
            npm ci --prefix "$package_dir" || return 1
    done < <(find "${HOME_DIR}/.agents" \( -name node_modules -o -name .git \) -prune -o \
        -name package-lock.json -type f -print)
}

__install_global_npm_package() {
    local pkg="$1"
    local mode="${2:-install}"
    local global_root
    global_root="$(npm root -g 2>/dev/null || true)"

    if [[ "$mode" != "update" && -n "$global_root" && -d "${global_root}/${pkg}" ]]; then
        __print_success "${pkg} is installed globally"
        return 0
    fi

    __print_info "Installing global npm package: ${pkg}"
    npm_config_progress=false npm_config_audit=false npm_config_fund=false \
        npm install -g "$pkg" || return 1
    __print_success "${pkg} installed globally"
}

__vp_bin_path() {
    printf '%s/vite-plus/bin/vp\n' "${XDG_DATA_HOME}"
}

__install_vite_plus() {
    local vp_bin
    vp_bin="$(__vp_bin_path)"
    if [[ -x "$vp_bin" ]]; then
        __print_success "Vite+ (vp) is installed"
        return 0
    fi

    __print_info "Installing Vite+ (vp)..."
    local registry
    registry="$(npm config get registry 2>/dev/null || true)"
    NPM_CONFIG_REGISTRY="$registry" \
    VP_ENV_FORBIDDEN=1 \
    VP_SELF_SETUP_NO_MODIFY_PATH=1 \
        __run_remote_installer "https://vite.plus" bash || return 1
    __print_success "Vite+ (vp) installed"
}

component_node_tools_install() {
    if ! __command_exists npm; then
        __print_warning "npm not found; skipping Node tools"
        return 1
    fi

    local status=0
    __try "Skill npm dependencies" __install_skill_npm_deps || status=1
    __try "Install pele" __install_global_npm_package pele install || status=1
    __try "Install pnpm" __install_global_npm_package pnpm install || status=1
    __try "Install bun" __install_global_npm_package bun install || status=1
    __try "Install Vite+ (vp)" __install_vite_plus || status=1
    return "$status"
}

component_node_tools_update() {
    if ! __command_exists npm; then
        __print_warning "npm not found; skipping Node tools update"
        return 1
    fi

    local status=0
    __try "Skill npm dependencies" __install_skill_npm_deps || status=1
    __try "Update pele" __install_global_npm_package pele update || status=1
    __try "Update pnpm" __install_global_npm_package pnpm update || status=1
    __try "Update bun" __install_global_npm_package bun update || status=1
    __try "Install Vite+ (vp)" __install_vite_plus || status=1
    return "$status"
}

__pele_installed() {
    local global_root
    global_root="$(npm root -g 2>/dev/null)" || return 1
    [[ -d "${global_root}/pele" ]]
}

__vp_installed() {
    [[ -x "$(__vp_bin_path)" ]] || __command_exists vp
}

__web_search_deps_installed() {
    local pkg_dir="${HOME_DIR}/.agents/skills/web-search"
    [[ ! -f "${pkg_dir}/package-lock.json" ]] || [[ -f "${pkg_dir}/node_modules/.package-lock.json" ]]
}

component_node_tools_check() {
    __doctor_check --warn --hint "install Node via packages or linux_extras" "npm is installed" __command_exists npm || return 0
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only node_tools" "web-search skill npm dependencies are installed" __web_search_deps_installed
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only node_tools" "pele is installed globally" __pele_installed
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only node_tools" "pnpm is installed" __command_exists pnpm
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only node_tools" "bun is installed" __command_exists bun
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only node_tools" "Vite+ (vp) is installed" __vp_installed
}
