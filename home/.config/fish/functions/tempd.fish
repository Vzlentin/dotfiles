function tempd -d "Change to a new temporary directory"
    set -l tmpdir (mktemp -d)
    or return
    cd "$tmpdir"
    echo "$tmpdir"
end
