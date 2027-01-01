# GNU Stow links home/ into ~ and maintains ~/.local/bin/dot.

__define_component stow all required yes "Stow dotfiles"

STOW_SHARED_DIRECTORIES=(
    .config
    .config/git
    .config/fish
    .config/fish/conf.d
    .config/herdr
    .config/hunk
    .local
    .local/bin
    .agents
    .agents/skills
    .claude
    .gemini/config
    .pi
    .pi/agent
    .pi/agent/extensions
    .pi/agent/prompts
)

# Resolve symlinks to a canonical path for both files and directories (Bash 3.2 safe).
__canonical_path() {
    local target="$1"
    local dir
    while [[ -L "$target" ]]; do
        dir="$(cd -P "$(dirname "$target")" 2>/dev/null && pwd)" || return 1
        target="$(readlink "$target")"
        [[ "$target" == /* ]] || target="${dir}/${target}"
    done
    if [[ -d "$target" ]]; then
        (cd -P "$target" 2>/dev/null && pwd)
    else
        dir="$(cd -P "$(dirname "$target")" 2>/dev/null && pwd)" || return 1
        printf '%s/%s\n' "$dir" "$(basename "$target")"
    fi
}

# Resolve a symlink's destination even when the target does not exist.
__resolve_symlink_target() {
    local link="$1"
    local raw dir
    raw="$(readlink "$link")" || return 1
    if [[ "$raw" == /* ]]; then
        printf '%s\n' "$raw"
    else
        dir="$(cd -P "$(dirname "$link")" 2>/dev/null && pwd)" || return 1
        # Normalize /../ components when possible via parent dir, else join cleanly.
        if [[ -e "${dir}/${raw}" ]]; then
            __canonical_path "${dir}/${raw}"
        else
            local base parent_raw
            base="$(basename "$raw")"
            parent_raw="$(dirname "$raw")"
            if [[ -d "${dir}/${parent_raw}" ]]; then
                printf '%s/%s\n' "$(cd -P "${dir}/${parent_raw}" && pwd)" "$base"
            else
                printf '%s/%s\n' "$dir" "$raw"
            fi
        fi
    fi
}

# True when ~/<relative_path> resolves to $DOTFILES_DIR/home/<relative_path>.
__path_is_stowed() {
    local relative_path="$1"
    [[ -e "${HOME}/${relative_path}" ]] || return 1
    local target_real source_real
    target_real="$(__canonical_path "${HOME}/${relative_path}")" || return 1
    source_real="$(__canonical_path "${HOME_DIR}/${relative_path}")" || return 1
    [[ "$target_real" == "$source_real" ]]
}

__symlink_points_into_repo_home() {
    local link="$1"
    [[ -L "$link" ]] || return 1
    local resolved
    resolved="$(__resolve_symlink_target "$link" 2>/dev/null)" || return 1
    [[ "$resolved" == "${HOME_DIR}/"* || "$resolved" == "$HOME_DIR" ]]
}

__ensure_xdg_parent_dirs() {
    mkdir -p \
        "${XDG_CONFIG_HOME}/npm" \
        "${XDG_STATE_HOME}/node" \
        "${XDG_STATE_HOME}/python" \
        "${XDG_STATE_HOME}/dot"
}

__shared_stow_directories_are_real() {
    local shared_directory
    for shared_directory in "${STOW_SHARED_DIRECTORIES[@]}"; do
        [[ -d "${HOME}/${shared_directory}" && ! -L "${HOME}/${shared_directory}" ]] || return 1
    done
}

__create_shared_stow_directories() {
    local shared_directory needs_unstow=false
    for shared_directory in "${STOW_SHARED_DIRECTORIES[@]}"; do
        if [[ -L "${HOME}/${shared_directory}" ]] && __symlink_points_into_repo_home "${HOME}/${shared_directory}"; then
            needs_unstow=true
        fi
    done

    if [[ "$needs_unstow" == true ]]; then
        __print_warning "Unfolding symlinked shared directories before stowing"
        stow -D -d "$DOTFILES_DIR" -t "$HOME" home || return 1
    fi

    for shared_directory in "${STOW_SHARED_DIRECTORIES[@]}"; do
        mkdir -p "${HOME}/${shared_directory}" || return 1
    done
}

# Remove stale (broken) or legacy absolute symlinks pointing into $DOTFILES_DIR/home/.
__clean_repo_home_symlinks() {
    local search_roots=("$HOME")
    local entry target_root
    for entry in "${HOME_DIR}"/.[!.]* "${HOME_DIR}"/*; do
        [[ -d "$entry" && ! -L "$entry" ]] || continue
        target_root="${HOME}/$(basename "$entry")"
        [[ -d "$target_root" && ! -L "$target_root" ]] && search_roots+=("$target_root")
    done

    local link raw removed=0
    while IFS= read -r -d '' link; do
        raw="$(readlink "$link" 2>/dev/null || true)"
        if [[ "$raw" == "${HOME_DIR}/"* ]] || { [[ ! -e "$link" ]] && __symlink_points_into_repo_home "$link"; }; then
            rm -f "$link"
            removed=$((removed + 1))
        fi
    done < <(find "$HOME" -maxdepth 1 -type l -print0 2>/dev/null)

    local idx
    for (( idx = 1; idx < ${#search_roots[@]}; idx++ )); do
        target_root="${search_roots[$idx]}"
        while IFS= read -r -d '' link; do
            raw="$(readlink "$link" 2>/dev/null || true)"
            if [[ "$raw" == "${HOME_DIR}/"* ]] || { [[ ! -e "$link" ]] && __symlink_points_into_repo_home "$link"; }; then
                rm -f "$link"
                removed=$((removed + 1))
            fi
        done < <(find "$target_root" \( -name node_modules -o -name .git -o -name web-search-cdp-profile-chrome \) -prune -o -type l -print0 2>/dev/null)
    done

    if (( removed > 0 )); then
        __print_info "Cleaned ${removed} stale or legacy repo symlink(s)"
    fi
}

# True when every file under a directory is a symlink into $DOTFILES_DIR/home/.
__holds_only_repo_links() {
    local directory="$1" entry
    while IFS= read -r -d '' entry; do
        __symlink_points_into_repo_home "$entry" || return 1
    done < <(find "$directory" ! -type d -print0)
}

# Codex ignores a skill whose SKILL.md is a symlink, so the skill folder must be the link.
# Stow only links a folder that does not exist yet.
__clear_skill_folders_of_links() {
    local source target
    for source in "${HOME_DIR}"/.agents/skills/*/; do
        target="${HOME}/.agents/skills/$(basename "$source")"
        if [[ -d "$target" && ! -L "$target" ]] && __holds_only_repo_links "$target"; then
            rm -r "$target" || return 1
        fi
    done
}

__skill_folders_are_links() {
    local source
    for source in "${HOME_DIR}"/.agents/skills/*/; do
        [[ -L "${HOME}/.agents/skills/$(basename "$source")" ]] || return 1
    done
}

__backup_stow_conflicts() {
    local conflicts
    conflicts="$(stow -n -R -v -d "$DOTFILES_DIR" -t "$HOME" home 2>&1 \
        | sed -n \
            -e 's/.*existing target is not owned by stow: //p' \
            -e 's/.*existing target is neither a link nor a directory: //p' \
            -e 's/.*over existing target \(.*\) since neither a link nor a directory.*/\1/p' \
        | sort -u)"
    [[ -z "$conflicts" ]] && return 0

    local real_conflicts=() target
    while IFS= read -r target; do
        [[ -z "$target" ]] && continue
        if __symlink_points_into_repo_home "${HOME}/${target}"; then
            rm -f "${HOME}/${target}"
        else
            real_conflicts+=("$target")
        fi
    done <<< "$conflicts"

    [[ ${#real_conflicts[@]} -eq 0 ]] && return 0

    __print_warning "These files block stow:"
    for target in "${real_conflicts[@]}"; do
        printf '    ~/%s\n' "$target"
    done
    if ! __confirm "Move them to ~/.dot-backup/ and continue?" "y"; then
        return 1
    fi

    local backup_dir="${HOME}/.dot-backup/$(date +%Y%m%d-%H%M%S)"
    for target in "${real_conflicts[@]}"; do
        mkdir -p "${backup_dir}/$(dirname "$target")"
        mv "${HOME}/${target}" "${backup_dir}/${target}" || return 1
    done
    __print_info "Backed up stow conflicts to ${backup_dir}"
}

__link_dot_bin() {
    mkdir -p "${HOME}/.local/bin"
    local target="${DOT_ROOT}/bin/dot"
    local link="${HOME}/.local/bin/dot"
    if [[ -L "$link" && "$(readlink "$link")" == "$target" ]]; then
        return 0
    fi
    ln -sfn "$target" "$link"
    __print_success "Linked ~/.local/bin/dot -> ${target}"
}

__dot_bin_linked() {
    [[ -L "${HOME}/.local/bin/dot" ]] \
        && [[ "$(__canonical_path "${HOME}/.local/bin/dot")" == "$(__canonical_path "${DOT_ROOT}/bin/dot")" ]]
}

__stow_dotfiles() {
    if ! __command_exists stow; then
        __print_error "GNU Stow is not installed (run: ${SCRIPT_NAME} init --only packages)"
        return 1
    fi

    __ensure_xdg_parent_dirs || return 1
    __create_shared_stow_directories || {
        __print_error "Failed to prepare shared directories for stow"
        return 1
    }
    __clean_repo_home_symlinks
    __clear_skill_folders_of_links || return 1
    __backup_stow_conflicts || {
        __print_error "Failed to stow dotfiles: blocking files remain"
        return 1
    }

    __print_info "Stowing ${HOME_DIR} into ${HOME}..."
    if ! stow -R -d "$DOTFILES_DIR" -t "$HOME" home; then
        __print_error "GNU Stow failed"
        return 1
    fi

    __link_dot_bin || return 1
    __print_success "Dotfiles stowed"
}

component_stow_install() {
    __stow_dotfiles
}

component_stow_check() {
    __doctor_check --hint "run: ${SCRIPT_NAME} init --only packages" "GNU Stow is installed" __command_exists stow || return 1
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} stow" \
        "Shared stow directories are real directories" __shared_stow_directories_are_real
    __doctor_check --warn --hint "move your own files out of the skill folders in ~/.agents/skills, then run: ${SCRIPT_NAME} stow" \
        "Skill folders are symlinks" __skill_folders_are_links
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} stow" \
        "${HOME}/.config/fish/config.fish resolves into dotfiles repo" __path_is_stowed .config/fish/config.fish
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} stow" \
        "${HOME}/.local/bin/dot points to dot/bin/dot" __dot_bin_linked

    local broken_links=0 link
    while IFS= read -r -d '' link; do
        [[ -e "$link" ]] || broken_links=$((broken_links + 1))
    done < <(find "$HOME" -maxdepth 3 \( -name node_modules -o -name web-search-cdp-profile-chrome \) -prune -o -type l -print0 2>/dev/null)

    if (( broken_links == 0 )); then
        __print_success "No broken symlinks in ~ (depth 3)"
    else
        __print_warning "Found ${broken_links} broken symlink(s) in ~ (depth 3)"
    fi

    local dirty_home
    dirty_home="$(git -C "$DOTFILES_DIR" status --porcelain -- home 2>/dev/null || true)"
    if [[ -n "$dirty_home" ]]; then
        __print_warning "Uncommitted changes under home/:"
        sed 's/^/    /' <<< "$dirty_home"
    else
        __print_success "No uncommitted changes under home/"
    fi
}
