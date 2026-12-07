# Rex terminal multiplexer settings and configuration reload (macOS).

__define_component rex darwin optional no "Rex"

REX_DEFAULTS_DOMAIN="com.superlogical.rex"
REX_DEFAULTS_FILE="${HOME_DIR}/.config/rex/macos-defaults.conf"
REX_BUNDLED_CLI="${HOME}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"

__rex_cli() {
    if [[ -n "${REX_BIN_DIR:-}" && -x "${REX_BIN_DIR}/rex" ]]; then
        printf '%s\n' "${REX_BIN_DIR}/rex"
    elif __command_exists rex; then
        command -v rex
    elif [[ -x "$REX_BUNDLED_CLI" ]]; then
        printf '%s\n' "$REX_BUNDLED_CLI"
    else
        return 1
    fi
}

__rex_present() {
    if [[ -f "${HOME}/Library/Preferences/${REX_DEFAULTS_DOMAIN}.plist" ]] \
        || defaults read "$REX_DEFAULTS_DOMAIN" >/dev/null 2>&1; then
        return 0
    fi
    local dir app bundle_id
    for dir in /Applications "${HOME}/Applications"; do
        for app in "${dir}"/*.app; do
            [[ -d "$app" ]] || continue
            bundle_id="$(defaults read "${app}/Contents/Info" CFBundleIdentifier 2>/dev/null || true)"
            if [[ "$bundle_id" == "$REX_DEFAULTS_DOMAIN" ]]; then
                return 0
            fi
        done
    done
    return 1
}

__reload_rex_config() {
    local rex_bin
    if ! rex_bin="$(__rex_cli)"; then
        __print_info "rex CLI not found; skipping config check and reload"
        return 0
    fi

    if ! "$rex_bin" config check >/dev/null; then
        __print_error "Rex config check failed; run '${rex_bin} config check'"
        return 1
    fi

    if "$rex_bin" --autostart=false server status >/dev/null 2>&1; then
        "$rex_bin" --autostart=false config reload >/dev/null || return 1
        __print_success "Rex config reloaded"
    else
        __print_success "Rex config is valid"
    fi
}

component_rex_install() {
    local status=0
    if __rex_present; then
        if [[ -f "$REX_DEFAULTS_FILE" ]]; then
            __try "Rex macOS defaults" __apply_defaults_file "$REX_DEFAULTS_DOMAIN" "$REX_DEFAULTS_FILE" || status=1
        fi
    else
        __print_info "Rex is not installed; skipping macOS defaults"
    fi

    __try "Rex config reload" __reload_rex_config || status=1
    return "$status"
}

component_rex_check() {
    local rex_bin
    if rex_bin="$(__rex_cli)"; then
        __doctor_check --warn --hint "run: rex config check" "Rex config passes check" "$rex_bin" config check
    else
        __print_warning "rex CLI not found (launch Rex once to install Rex Server.app)"
    fi

    if __rex_present && [[ -f "$REX_DEFAULTS_FILE" ]]; then
        local drift
        drift="$(__defaults_file_drift "$REX_DEFAULTS_DOMAIN" "$REX_DEFAULTS_FILE" 2>/dev/null || true)"
        __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only rex" \
            "Rex macOS defaults match home/.config/rex/macos-defaults.conf" \
            __check_defaults_file "$REX_DEFAULTS_DOMAIN" "$REX_DEFAULTS_FILE"
        if [[ -n "$drift" ]]; then
            __print_info "Drifted Rex defaults keys:"
            sed 's/^/    /' <<< "$drift"
        fi
    fi
}
