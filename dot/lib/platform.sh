# Platform detection, XDG and npm environment exports, and PATH normalization.

__prepend_path_once() {
    local dir="$1"
    [[ -n "$dir" ]] || return 0
    case ":${PATH}:" in
        *":${dir}:"*) ;;
        *) PATH="${dir}:${PATH}" ;;
    esac
}

__detect_platform() {
    local kernel_name="${1:-$(uname -s)}"
    local os_release_file="${2:-/etc/os-release}"
    local proc_version_file="${3:-/proc/version}"

    case "$kernel_name" in
        Darwin) DOT_OS="darwin" ;;
        Linux) DOT_OS="linux" ;;
        *) DOT_OS="unknown" ;;
    esac

    DOT_IS_WSL=false
    if [[ "$DOT_OS" == "linux" ]]; then
        if [[ -n "${WSL_DISTRO_NAME:-}" || -n "${WSL_INTEROP:-}" ]]; then
            DOT_IS_WSL=true
        elif [[ -r "$proc_version_file" ]] && grep -qiE '(microsoft|wsl)' "$proc_version_file"; then
            DOT_IS_WSL=true
        fi
    fi

    DOT_PKG_MGR="none"
    if [[ "$DOT_OS" == "darwin" ]]; then
        DOT_PKG_MGR="brew"
    elif [[ "$DOT_OS" == "linux" && -r "$os_release_file" ]]; then
        local os_release_ids
        os_release_ids="$(awk -F= '$1 == "ID" || $1 == "ID_LIKE" { gsub(/"/, "", $2); printf "%s ", $2 }' "$os_release_file")"
        case " ${os_release_ids} " in
            *" debian "*|*" ubuntu "*) DOT_PKG_MGR="apt" ;;
        esac
    fi
}

__init_platform_env() {
    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
    export XDG_CACHE_HOME="${XDG_CACHE_HOME:-${HOME}/.cache}"
    export XDG_DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
    export XDG_STATE_HOME="${XDG_STATE_HOME:-${HOME}/.local/state}"

    export NPM_CONFIG_PREFIX="${NPM_CONFIG_PREFIX:-${HOME}/.local}"
    export NPM_CONFIG_USERCONFIG="${NPM_CONFIG_USERCONFIG:-${XDG_CONFIG_HOME}/npm/npmrc}"
    export NPM_CONFIG_CACHE="${NPM_CONFIG_CACHE:-${XDG_CACHE_HOME}/npm}"

    if [[ -z "${DOT_PATH_INITIALIZED:-}" ]]; then
        if [[ "$DOT_OS" == "darwin" ]]; then
            if [[ -d "/opt/homebrew/bin" ]]; then
                __prepend_path_once "/opt/homebrew/bin"
            elif [[ -d "/usr/local/bin" ]]; then
                __prepend_path_once "/usr/local/bin"
            fi
        fi
        __prepend_path_once "${CARGO_HOME:-${HOME}/.cargo}/bin"
        __prepend_path_once "${HOME}/.local/bin"
        export PATH
        DOT_PATH_INITIALIZED=1
    fi
}

__detect_platform "$(uname -s)" /etc/os-release /proc/version
__init_platform_env
