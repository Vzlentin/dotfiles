# dot edit: open the dotfiles repository in $EDITOR.

cmd_edit_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} edit

Open ${DOTFILES_DIR} in \${EDITOR:-nvim}.
EOF
}

cmd_edit() {
    __require_no_args edit "$@" || return 1
    local editor="${EDITOR:-nvim}"
    if ! __command_exists "$editor"; then
        __print_error "Editor not found: ${editor}"
        return 1
    fi
    cd "$DOTFILES_DIR" && exec "$editor" .
}
