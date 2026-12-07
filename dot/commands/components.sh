# dot components: print aligned table of registered components.

cmd_components_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} components

List all registered components in execution order with their OS filter,
requirement level, minimal flag, and description.
EOF
}

cmd_components() {
    __require_no_args components "$@" || return 1

    printf '%-14s %-8s %-10s %-8s %s\n' "NAME" "OS" "REQ" "MINIMAL" "TITLE"
    printf '%-14s %-8s %-10s %-8s %s\n' "--------------" "--------" "----------" "--------" "-----"

    local name
    for name in "${DOT_COMPONENT_ORDER[@]}"; do
        printf '%-14s %-8s %-10s %-8s %s\n' \
            "$name" \
            "$(__component_os "$name")" \
            "$(__component_requirement "$name")" \
            "$(__component_minimal "$name")" \
            "$(__component_title "$name")"
    done
}
