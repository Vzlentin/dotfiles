# Network download helpers.
# Remote install scripts are always saved to a temp file before execution.

__download_url() {
    local url="$1"
    local destination="$2"
    local output_args=(-o "$destination")
    [[ "$destination" == "-" ]] && output_args=()

    curl --fail --location --silent --show-error \
        --retry 3 --connect-timeout 15 --max-time 300 \
        ${output_args[@]+"${output_args[@]}"} "$url"
}

__run_remote_installer() {
    local url="$1"
    local interpreter="$2"
    shift 2

    (
        script="$(mktemp)" || exit 1
        trap 'rm -f "${script:-}"' EXIT HUP INT TERM

        if ! __download_url "$url" "$script"; then
            __print_error "Remote installer download failed: ${url}"
            exit 1
        fi

        "$interpreter" "$script" "$@"
    )
}
