# Terminal output helpers, status printers, prompts, and doctor check wrapper.

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[0;33m'
    BLUE='\033[0;34m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    RESET='\033[0m'
else
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    CYAN=''
    BOLD=''
    RESET=''
fi

DOT_WARNING_COUNT=0

__print_header() {
    printf '\n%b==>%b %b%s%b\n' "${BOLD}${BLUE}" "${RESET}" "${BOLD}" "$1" "${RESET}"
}

__print_success() {
    printf '%b✓%b %s\n' "${GREEN}" "${RESET}" "$1"
}

__print_error() {
    printf '%b✗%b %s\n' "${RED}" "${RESET}" "$1" >&2
}

__print_warning() {
    DOT_WARNING_COUNT=$((DOT_WARNING_COUNT + 1))
    printf '%b⚠%b %s\n' "${YELLOW}" "${RESET}" "$1"
}

__print_info() {
    printf '%bℹ%b %s\n' "${CYAN}" "${RESET}" "$1"
}

__command_exists() {
    command -v "$1" >/dev/null 2>&1
}

__list_contains() {
    local needle="$1"
    local values="$2"
    grep -Fqx -- "$needle" <<< "$values"
}

__confirm() {
    local prompt="${1:-Continue?}"
    local default="${2:-n}"
    local suffix="[y/N]: "
    local response=""

    if [[ "$default" == "y" ]]; then
        suffix="[Y/n]: "
    fi

    if [[ "${DOT_HEADLESS:-false}" == "true" || ! -t 0 ]]; then
        __print_info "${prompt} ${suffix}${default} (non-interactive)"
        [[ "$default" == "y" ]]
        return
    fi

    read -r -p "${prompt} ${suffix}" response
    case "$response" in
        [yY][eE][sS]|[yY]) return 0 ;;
        [nN][oO]|[nN]) return 1 ;;
        "") [[ "$default" == "y" ]] ;;
        *) return 1 ;;
    esac
}

__require_no_args() {
    local command_name="$1"
    shift
    if [[ $# -gt 0 ]]; then
        __print_error "Unexpected argument for '${command_name}': $1"
        __print_info "Run '${SCRIPT_NAME} ${command_name} --help' for usage"
        return 1
    fi
}

__try() {
    local description="$1"
    shift
    if "$@"; then
        return 0
    fi
    __print_warning "${description} failed; continuing"
    return 1
}

__doctor_check() {
    local severity="error"
    local hint=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --warn)
                severity="warning"
                shift
                ;;
            --hint)
                hint="$2"
                shift 2
                ;;
            *)
                break
                ;;
        esac
    done

    local label="$1"
    shift

    if "$@" >/dev/null 2>&1; then
        __print_success "$label"
        return 0
    fi

    if [[ "$severity" == "warning" ]]; then
        __print_warning "Check failed: ${label}${hint:+ (${hint})}"
        return 0
    fi

    __print_error "Check failed: ${label}${hint:+ (${hint})}"
    return 1
}
