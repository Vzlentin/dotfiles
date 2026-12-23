# mux and recall, from a checkout of their repository. Their setup script links the commands.

__define_component mux all optional no "mux and recall"

MUX_REPO_URL="https://github.com/Vzlentin/mux"

# The checkout that ~/.local/bin/mux comes from, or the default place for a new one.
__mux_checkout() {
    local command="${HOME}/.local/bin/mux" checkout
    if [[ -e "$command" ]]; then
        checkout="$(dirname "$(dirname "$(__canonical_path "$command")")")"
        if [[ -x "${checkout}/setup" ]]; then
            printf '%s\n' "$checkout"
            return 0
        fi
    fi
    printf '%s\n' "${XDG_DATA_HOME:-${HOME}/.local/share}/mux"
}

component_mux_install() {
    local checkout
    checkout="$(__mux_checkout)"
    if [[ ! -d "$checkout" ]]; then
        __print_info "Cloning mux into ${checkout}..."
        git clone --quiet "$MUX_REPO_URL" "$checkout" || return 1
    fi
    "${checkout}/setup"
}

component_mux_update() {
    local checkout
    checkout="$(__mux_checkout)"
    if [[ -d "$checkout" ]]; then
        git -C "$checkout" pull --quiet --ff-only || return 1
    fi
    component_mux_install || return 1
    # Not only when the pull brings something: on a machine where I edit mux, the new code is already there.
    "$(__mux_checkout)/recall/service" --if-installed
}

component_mux_check() {
    local command
    for command in mux recall; do
        __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only mux" "${command} is installed" __command_exists "$command"
    done
}
