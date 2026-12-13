# Homebrew and Rex CLI paths on macOS.
if test (uname) = Darwin
    if test -x /opt/homebrew/bin/brew
        /opt/homebrew/bin/brew shellenv fish | source
    else if test -x /usr/local/bin/brew
        /usr/local/bin/brew shellenv fish | source
    end

    # Rex CLI (installed by the Rex app with its server). Versions/Current follows
    # app updates. Inside Rex panes, REX_BIN_DIR (config.fish) still goes first.
    set -l rex_cli_dir "$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
    if test -x "$rex_cli_dir/rex"
        fish_add_path --global --path "$rex_cli_dir"
    end
end

# User binary paths.
if test -d "$HOME/.cargo/bin"
    fish_add_path --global --path "$HOME/.cargo/bin"
end

# Pi's managed launcher; moved before ~/.local/bin below so ~/.local/bin wins
# while the launcher still comes ahead of the npm folder.
if test -d "$HOME/.pi/agent/bin"
    fish_add_path --global --path --move "$HOME/.pi/agent/bin"
end
if test -d "$HOME/.local/bin"
    fish_add_path --global --path --move "$HOME/.local/bin"
end

# Pi's npm folder has workflows and harness commands; append last so its older
# pi binary never shadows the managed launcher.
if test -d "$HOME/.pi/agent/npm/node_modules/.bin"
    fish_add_path --global --append --path "$HOME/.pi/agent/npm/node_modules/.bin"
end
