# Tools that run from a checkout of their repository. The setup script of the repository installs them.

# The checkout that ~/.local/bin/<name> comes from, or the default place for a new one.
__checkout_of() {
    local name="$1" command="${HOME}/.local/bin/$1" checkout origin
    if [[ -e "$command" ]]; then
        checkout="$(git -C "$(dirname "$(__canonical_path "$command")")" rev-parse --show-toplevel 2>/dev/null || true)"
        origin="$(git -C "${checkout:-/}" remote get-url origin 2>/dev/null || true)"
        if [[ "${origin%.git}" == */"$name" ]]; then
            printf '%s\n' "$checkout"
            return 0
        fi
    fi
    printf '%s\n' "${XDG_DATA_HOME}/${name}"
}

__install_checkout() {
    local name="$1" checkout
    checkout="$(__checkout_of "$name")"
    if [[ ! -d "$checkout" ]]; then
        __print_info "Cloning ${name} into ${checkout}..."
        git clone --quiet "https://github.com/Vzlentin/${name}" "$checkout" || return 1
    fi
    "${checkout}/setup"
}

__update_checkout() {
    local name="$1" checkout
    checkout="$(__checkout_of "$name")"
    if [[ -d "$checkout" ]]; then
        git -C "$checkout" pull --quiet --ff-only || return 1
    fi
    __install_checkout "$name"
}
