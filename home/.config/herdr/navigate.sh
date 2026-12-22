#!/bin/sh
# Vim-aware pane navigation: navigate.sh <h|j|k|l>
# Neovim gets the key and crosses to the next pane itself, through
# home/.config/nvim/lua/smart-splits-backend-herdr.lua. In other panes Herdr moves focus.
# At the outer edge only ctrl+l reaches the terminal, so it still clears a shell.
set -eu

herdr="$HERDR_BIN_PATH"
pane="$HERDR_ACTIVE_PANE_ID"
key="$1"
case "$key" in
    h) direction=left ;;
    j) direction=down ;;
    k) direction=up ;;
    l) direction=right ;;
    *) exit 2 ;;
esac

if "$herdr" pane process-info --pane "$pane" | jq -e '
    any(.result.process_info.foreground_processes[] | .name, .argv0;
        . // "" | ascii_downcase | test("(^|/)(vi|vim|nvim|view|vimdiff|nvimdiff)$"))' >/dev/null; then
    exec "$herdr" pane send-keys "$pane" "ctrl+$key"
fi

moved=$("$herdr" pane focus --pane "$pane" --direction "$direction" | jq -r '.result.focus.changed')
if [ "$key" = l ] && [ "$moved" = false ]; then
    exec "$herdr" pane send-keys "$pane" ctrl+l
fi
