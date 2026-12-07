function ghmepi --description "Run ghme and pass its output to pi with the artifacts skill"
    set -l lines (ghme $argv)
    set -l ghme_status $status
    if test $ghme_status -ne 0
        echo "ghmepi: ghme failed with status $ghme_status" >&2
        return $ghme_status
    end

    set -l output (string join \n -- $lines | string collect)
    if test -z "$output"
        echo "ghmepi: ghme returned empty output" >&2
        return 1
    end

    pi "$output" "/skill:artifacts"
end
