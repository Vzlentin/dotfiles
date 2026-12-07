# Component runner: executes install, update, or check across selected components.

DOT_DRY_RUN=false

DOT_RESULT_NAMES=()
DOT_RESULT_STATUSES=()
DOT_RESULT_SECONDS=()

__record_component_result() {
    DOT_RESULT_NAMES+=("$1")
    DOT_RESULT_STATUSES+=("$2")
    DOT_RESULT_SECONDS+=("$3")
}

__run_component_phase() {
    local phase="$1"
    case "$phase" in
        install|update|check) ;;
        *)
            __print_error "Unknown component phase '${phase}': expected install, update, or check"
            return 1
            ;;
    esac

    DOT_RESULT_NAMES=()
    DOT_RESULT_STATUSES=()
    DOT_RESULT_SECONDS=()

    local selected=()
    local name
    for name in ${DOT_COMPONENTS[@]+"${DOT_COMPONENTS[@]}"}; do
        if __component_is_selected "$name"; then
            selected+=("$name")
        fi
    done

    if [[ ${#selected[@]} -eq 0 ]]; then
        __print_warning "No components selected for this machine"
        return 0
    fi

    local index=0
    local total="${#selected[@]}"
    local phase_function started warnings_before status
    local required_failed=false

    for name in "${selected[@]}"; do
        index=$((index + 1))
        printf '\n%b[%d/%d]%b %s %b(%s)%b\n' \
            "${BOLD}" "$index" "$total" "${RESET}" \
            "$(__component_title "$name")" "${CYAN}" "$name" "${RESET}"

        if ! phase_function="$(__component_phase_function "$name" "$phase")"; then
            __print_info "No ${phase} step"
            __record_component_result "$name" "none" 0
            continue
        fi

        if [[ "$DOT_DRY_RUN" == true ]]; then
            __print_info "Would run ${phase_function}"
            __record_component_result "$name" "planned" 0
            continue
        fi

        started=$SECONDS
        warnings_before=$DOT_WARNING_COUNT
        if "$phase_function"; then
            status="ok"
            if (( DOT_WARNING_COUNT > warnings_before )); then
                status="warnings"
            fi
        else
            status="failed"
        fi
        __record_component_result "$name" "$status" $((SECONDS - started))

        if [[ "$status" == "failed" ]] && __component_is_required "$name"; then
            required_failed=true
            if [[ "$phase" != "check" ]]; then
                __print_error "Required component ${name} failed; stopping"
                break
            fi
        fi
    done

    __print_component_summary "$phase"
    [[ "$required_failed" == false ]]
}

__print_component_summary() {
    local phase="$1"
    __print_header "Summary (${phase})"
    [[ ${#DOT_RESULT_NAMES[@]} -gt 0 ]] || return 0

    local i name status mark requirement
    local ok_count=0 warn_count=0 fail_count=0

    for i in "${!DOT_RESULT_NAMES[@]}"; do
        name="${DOT_RESULT_NAMES[$i]}"
        status="${DOT_RESULT_STATUSES[$i]}"
        case "$status" in
            ok)
                mark="${GREEN}✓${RESET}"
                ok_count=$((ok_count + 1))
                ;;
            warnings)
                mark="${YELLOW}⚠${RESET}"
                warn_count=$((warn_count + 1))
                ;;
            failed)
                mark="${RED}✗${RESET}"
                fail_count=$((fail_count + 1))
                ;;
            *)
                mark="${CYAN}·${RESET}"
                ;;
        esac
        requirement="optional"
        __component_is_required "$name" && requirement="required"
        printf '  %b %-14s %-9s %-8s %3ss\n' "$mark" "$name" "$status" "$requirement" "${DOT_RESULT_SECONDS[$i]}"
    done

    printf '\n  %b✓ %d ok%b · %b⚠ %d warnings%b · %b✗ %d failed%b\n' \
        "${GREEN}" "$ok_count" "${RESET}" \
        "${YELLOW}" "$warn_count" "${RESET}" \
        "${RED}" "$fail_count" "${RESET}"
}
