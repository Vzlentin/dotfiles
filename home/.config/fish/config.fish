set -g fish_greeting

set -q EDITOR; or set -gx EDITOR nvim
set -q VISUAL; or set -gx VISUAL $EDITOR

# Rex puts its server's rex CLI first on PATH, but startup files reorder PATH.
# Keep it first so rex matches the running server (must stay last).
# Skip system dirs: the Linux server package puts rex in /usr/bin, and moving
# that first would shadow ~/.local/bin (e.g. apt's old nvim over the release).
if set -q REX_BIN_DIR; and test -n "$REX_BIN_DIR"; and not contains -- $REX_BIN_DIR /usr/bin /bin /usr/local/bin /usr/sbin /sbin
    fish_add_path --path --prepend --move $REX_BIN_DIR
end

# opencode
fish_add_path /home/vzl/.opencode/bin

# Added by the Hunk installer (https://hunk.dev)
fish_add_path '/home/vzl/.hunk/bin'
