# Reusable macOS defaults helpers for "KEY TYPE VALUE" config files.
# Supported types: string, int, float, bool.

__defaults_value_matches() {
    local type="$1"
    local expected="$2"
    local current="$3"

    case "$type" in
        bool)
            case "$expected" in
                true|TRUE|yes|YES|1) expected="1" ;;
                false|FALSE|no|NO|0) expected="0" ;;
                *) return 1 ;;
            esac
            [[ "$current" == "$expected" ]]
            ;;
        int|float)
            [[ "$current" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || return 1
            awk -v a="$current" -v b="$expected" 'BEGIN { exit !(a + 0 == b + 0) }'
            ;;
        string)
            [[ "$current" == "$expected" ]]
            ;;
        *)
            [[ "$current" == "$expected" ]]
            ;;
    esac
}

__defaults_file_drift() {
    local domain="$1"
    local file="$2"
    [[ -f "$file" ]] || return 1

    local key type value current
    while read -r key type value; do
        [[ -z "$key" || "$key" == \#* ]] && continue
        current="$(defaults read "$domain" "$key" 2>/dev/null || true)"
        if ! __defaults_value_matches "$type" "$value" "$current"; then
            printf '%s\n' "$key"
        fi
    done < "$file"
}

__apply_defaults_file() {
    local domain="$1"
    local file="$2"

    if [[ ! -f "$file" ]]; then
        __print_warning "Defaults file not found: ${file}"
        return 0
    fi

    local key type value current
    local changed=0 failed=0
    while read -r key type value; do
        [[ -z "$key" || "$key" == \#* ]] && continue
        case "$type" in
            string|int|float|bool) ;;
            *)
                __print_error "Unsupported defaults type '${type}' for ${domain} ${key}"
                failed=1
                continue
                ;;
        esac

        current="$(defaults read "$domain" "$key" 2>/dev/null || true)"
        if __defaults_value_matches "$type" "$value" "$current"; then
            continue
        fi

        if ! defaults write "$domain" "$key" "-${type}" "$value"; then
            __print_error "Failed to write ${domain} ${key}"
            failed=1
            continue
        fi

        changed=$((changed + 1))
    done < "$file"

    if (( changed == 0 && failed == 0 )); then
        __print_success "${domain} defaults are up to date"
    elif (( changed > 0 )); then
        __print_success "Wrote ${changed} setting(s) to ${domain}"
    fi
    return "$failed"
}

__check_defaults_file() {
    local domain="$1"
    local file="$2"
    [[ -f "$file" ]] || return 1

    local drift
    drift="$(__defaults_file_drift "$domain" "$file")" || return 1
    if [[ -n "$drift" ]]; then
        printf '%s\n' "$drift"
        return 1
    fi
    return 0
}
