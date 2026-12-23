# Component registry and option parsing (Bash 3.2 compatible, no associative arrays).

DOT_COMPONENT_ORDER=(
    packages
    linux_extras
    stow
    rex
    node_tools
    theme
    python_tools
    skills
    mux
    recall
    fish
)

DOT_COMPONENTS=()
DOT_ONLY_COMPONENTS=""
DOT_SKIP_COMPONENTS=""
DOT_MINIMAL=false

DOT_OPTION_ONLY=""
DOT_OPTION_SKIP=""
DOT_OPTION_SHIFT=0

__define_component() {
    local name="$1"
    local os="$2"
    local requirement="$3"
    local minimal="$4"
    local title="$5"

    if [[ ! "$name" =~ ^[a-z][a-z0-9_]*$ ]]; then
        __print_error "Invalid component name '${name}': use lowercase letters, digits, and _"
        return 1
    fi
    case "$os" in
        all|darwin|linux) ;;
        *)
            __print_error "Invalid os '${os}' for component ${name}: expected all, darwin, or linux"
            return 1
            ;;
    esac
    case "$requirement" in
        required|optional) ;;
        *)
            __print_error "Invalid requirement '${requirement}' for component ${name}: expected required or optional"
            return 1
            ;;
    esac
    case "$minimal" in
        yes|no) ;;
        *)
            __print_error "Invalid minimal flag '${minimal}' for component ${name}: expected yes or no"
            return 1
            ;;
    esac
    if [[ -z "$title" ]]; then
        __print_error "Component ${name} requires a title"
        return 1
    fi

    printf -v "DOT_COMPONENT_OS__${name}" '%s' "$os"
    printf -v "DOT_COMPONENT_REQUIREMENT__${name}" '%s' "$requirement"
    printf -v "DOT_COMPONENT_MINIMAL__${name}" '%s' "$minimal"
    printf -v "DOT_COMPONENT_TITLE__${name}" '%s' "$title"
    DOT_COMPONENTS+=("$name")
}

__component_is_defined() {
    local os_var="DOT_COMPONENT_OS__$1"
    [[ -n "${!os_var:-}" ]]
}

__component_os() {
    local os_var="DOT_COMPONENT_OS__$1"
    printf '%s\n' "${!os_var}"
}

__component_requirement() {
    local req_var="DOT_COMPONENT_REQUIREMENT__$1"
    printf '%s\n' "${!req_var}"
}

__component_is_required() {
    local req_var="DOT_COMPONENT_REQUIREMENT__$1"
    [[ "${!req_var}" == "required" ]]
}

__component_minimal() {
    local min_var="DOT_COMPONENT_MINIMAL__$1"
    printf '%s\n' "${!min_var}"
}

__component_is_minimal() {
    local min_var="DOT_COMPONENT_MINIMAL__$1"
    [[ "${!min_var}" == "yes" ]]
}

__component_title() {
    local title_var="DOT_COMPONENT_TITLE__$1"
    printf '%s\n' "${!title_var}"
}

__component_phase_function() {
    local name="$1"
    local phase="$2"
    if declare -F "component_${name}_${phase}" >/dev/null; then
        printf '%s\n' "component_${name}_${phase}"
    elif [[ "$phase" == "update" ]] && declare -F "component_${name}_install" >/dev/null; then
        printf '%s\n' "component_${name}_install"
    else
        return 1
    fi
}

__append_component_option() {
    if [[ "$1" == "--only" ]]; then
        DOT_OPTION_ONLY="${DOT_OPTION_ONLY:+${DOT_OPTION_ONLY},}$2"
    else
        DOT_OPTION_SKIP="${DOT_OPTION_SKIP:+${DOT_OPTION_SKIP},}$2"
    fi
}

__parse_component_option() {
    DOT_OPTION_SHIFT=0
    case "${1:-}" in
        --minimal)
            DOT_MINIMAL=true
            DOT_OPTION_SHIFT=1
            ;;
        --dry-run)
            DOT_DRY_RUN=true
            DOT_OPTION_SHIFT=1
            ;;
        --only|--skip)
            if [[ $# -lt 2 || -z "$2" ]]; then
                __print_error "Option $1 needs a comma-separated list of components"
                return 1
            fi
            __append_component_option "$1" "$2"
            DOT_OPTION_SHIFT=2
            ;;
        --only=*|--skip=*)
            __append_component_option "${1%%=*}" "${1#*=}"
            DOT_OPTION_SHIFT=1
            ;;
    esac
}

__select_components() {
    local only_csv="$1"
    local skip_csv="$2"
    local name

    DOT_ONLY_COMPONENTS=" "
    DOT_SKIP_COMPONENTS=" "
    for name in ${only_csv//,/ }; do
        if ! __component_is_defined "$name"; then
            __print_error "Unknown component '${name}' in --only (list them with: ${SCRIPT_NAME} components)"
            return 1
        fi
        DOT_ONLY_COMPONENTS+="${name} "
    done
    for name in ${skip_csv//,/ }; do
        if ! __component_is_defined "$name"; then
            __print_error "Unknown component '${name}' in --skip (list them with: ${SCRIPT_NAME} components)"
            return 1
        fi
        DOT_SKIP_COMPONENTS+="${name} "
    done

    [[ "$DOT_ONLY_COMPONENTS" == " " ]] && DOT_ONLY_COMPONENTS=""
    [[ "$DOT_SKIP_COMPONENTS" == " " ]] && DOT_SKIP_COMPONENTS=""
    return 0
}

__component_is_selected() {
    local name="$1"
    local os
    os="$(__component_os "$name")"
    [[ "$os" == "all" || "$os" == "$DOT_OS" ]] || return 1

    if [[ "$DOT_MINIMAL" == true ]] && ! __component_is_minimal "$name"; then
        return 1
    fi
    if [[ -n "$DOT_ONLY_COMPONENTS" && "$DOT_ONLY_COMPONENTS" != *" ${name} "* ]]; then
        return 1
    fi
    [[ "$DOT_SKIP_COMPONENTS" != *" ${name} "* ]]
}

__load_components() {
    local name
    for name in "${DOT_COMPONENT_ORDER[@]}"; do
        # shellcheck source=/dev/null
        source "${DOT_LIB_DIR}/components/${name}.sh"
        if ! __component_is_defined "$name"; then
            __print_error "Component file components/${name}.sh did not call __define_component ${name}"
            return 1
        fi
        if ! declare -F "component_${name}_install" >/dev/null || ! declare -F "component_${name}_check" >/dev/null; then
            __print_error "Component ${name} must define component_${name}_install and component_${name}_check"
            return 1
        fi
    done
}
