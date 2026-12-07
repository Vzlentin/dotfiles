# dot stow: link home/ into ~ using GNU Stow.

cmd_stow_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} stow

Create required shared directories, clean up stale repo links, back up any
blocking files to ~/.dot-backup/, and stow home/ into ~.
EOF
}

cmd_stow() {
    __require_no_args stow "$@" || return 1
    __stow_dotfiles
}
