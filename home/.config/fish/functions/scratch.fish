function scratch -d "Open a temporary file in editor"
    set -l tmpfile (mktemp)
    or return
    if set -q EDITOR; and test -n "$EDITOR"
        $EDITOR $tmpfile
    else if command -q nvim
        nvim $tmpfile
    else if command -q vim
        vim $tmpfile
    else
        nano $tmpfile
    end
end
