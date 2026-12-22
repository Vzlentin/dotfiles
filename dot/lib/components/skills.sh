# Agent skills synced from public repositories via npx skills, plus Dia JS launcher on macOS.

__define_component skills all optional no "Agent skills"

DOT_SKILL_LOCK="${XDG_STATE_HOME}/skills/.skill-lock.json"

# Claude Code reads ~/.claude/skills and not ~/.agents/skills. It gets only these skills.
CLAUDE_SKILLS=(artifacts better-github-skill handoff multiplexer show-me vault)

__wanted_skills() {
    printf '%s %s\n' "Vzlentin/skills" "show-me"
    printf '%s %s\n' "Vzlentin/skills" "artifacts"
    printf '%s %s\n' "Vzlentin/skills" "writing-pr"
    printf '%s %s\n' "Vzlentin/skills" "chief-of-staff"
    printf '%s %s\n' "Vzlentin/skills" "multiplexer"
    printf '%s %s\n' "mattpocock/skills" "handoff"
    printf '%s %s\n' "mitsuhiko/agent-stuff" "librarian"
    printf '%s %s\n' "AVGVSTVS96/better-github-skill" "better-github-skill"
    if [[ "$DOT_OS" == "darwin" ]]; then
        printf '%s %s\n' "Vzlentin/skills" "dia"
    fi
}

__locked_skills() {
    if [[ -f "$DOT_SKILL_LOCK" ]] && __command_exists node; then
        node -e 'for (const name of Object.keys(require(process.argv[1]).skills ?? {})) console.log(name)' "$DOT_SKILL_LOCK" 2>/dev/null || true
    fi
}

__skills_cli() {
    (cd "$HOME" && XDG_STATE_HOME="$XDG_STATE_HOME" npx --yes skills "$@" </dev/null)
}

__skill_is_locally_managed() {
    local skill="$1"
    [[ -L "${HOME}/.agents/skills/${skill}" || -e "${HOME_DIR}/.agents/skills/${skill}" ]]
}

__setup_dia_launcher() {
    [[ "$DOT_OS" == "darwin" ]] || return 0
    local dia_script="${HOME}/.agents/skills/dia/dia.mjs"
    if [[ -d "/Applications/Dia.app" && -f "$dia_script" && ! -e "${HOME}/Applications/Dia (JS).app" ]]; then
        __print_info "Creating ~/Applications/Dia (JS).app..."
        if node "$dia_script" launcher </dev/null; then
            __print_success "Created ~/Applications/Dia (JS).app"
        else
            __print_warning "Failed to create ~/Applications/Dia (JS).app"
            return 1
        fi
    fi
}

__sync_skills() {
    if ! __command_exists npx; then
        __print_warning "npx not found; skipping agent skills sync"
        return 1
    fi

    local wanted wanted_names locked skill repository
    wanted="$(__wanted_skills)"
    wanted_names="$(awk '{print $2}' <<< "$wanted")"
    locked="$(__locked_skills)"

    local status=0

    if [[ -n "$locked" ]]; then
        while IFS= read -r skill; do
            [[ -z "$skill" ]] && continue
            if ! __list_contains "$skill" "$wanted_names" && ! __skill_is_locally_managed "$skill"; then
                __print_info "Removing unwanted skill: ${skill}"
                __skills_cli remove --global --yes "$skill" || status=1
            fi
        done <<< "$locked"
    fi

    while read -r repository skill; do
        [[ -z "$skill" ]] && continue
        if __skill_is_locally_managed "$skill"; then
            continue
        fi
        if [[ -n "$locked" ]] && __list_contains "$skill" "$locked"; then
            continue
        fi
        __print_info "Adding skill ${skill} (${repository})..."
        __skills_cli add "$repository" --global --agent pi --skill "$skill" --yes || status=1
    done <<< "$wanted"

    local updates=()
    if [[ -n "$locked" ]]; then
        while IFS= read -r skill; do
            [[ -z "$skill" ]] && continue
            if __list_contains "$skill" "$wanted_names" && ! __skill_is_locally_managed "$skill"; then
                updates+=("$skill")
            fi
        done <<< "$locked"
    fi

    if [[ ${#updates[@]} -gt 0 ]]; then
        __print_info "Updating skills: ${updates[*]}"
        __skills_cli update --global --yes "${updates[@]}" || status=1
    fi

    __setup_dia_launcher || status=1
    return "$status"
}

__link_claude_skills() {
    local skill link
    mkdir -p "${HOME}/.claude/skills" || return 1
    for skill in "${CLAUDE_SKILLS[@]}"; do
        link="${HOME}/.claude/skills/${skill}"
        if [[ ! -e "$link" && -e "${HOME}/.agents/skills/${skill}" ]]; then
            ln -sfn "../../.agents/skills/${skill}" "$link" || return 1
            __print_success "Linked ~/.claude/skills/${skill}"
        fi
    done
}

component_skills_install() {
    local status=0
    __sync_skills || status=1
    __link_claude_skills || status=1
    return "$status"
}

__skill_is_present() {
    local skill="$1"
    [[ -d "${HOME}/.agents/skills/${skill}" || -L "${HOME}/.agents/skills/${skill}" ]]
}

component_skills_check() {
    local claude_skill
    for claude_skill in "${CLAUDE_SKILLS[@]}"; do
        __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only skills" \
            "Claude Code has skill '${claude_skill}'" test -e "${HOME}/.claude/skills/${claude_skill}"
    done

    __doctor_check --warn --hint "install Node via packages or linux_extras" "npx is installed" __command_exists npx || return 0

    local wanted repository skill
    wanted="$(__wanted_skills)"
    while read -r repository skill; do
        [[ -z "$skill" ]] && continue
        __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only skills" \
            "Skill '${skill}' is installed" __skill_is_present "$skill"
    done <<< "$wanted"

    if [[ "$DOT_OS" == "darwin" && -d "/Applications/Dia.app" && -f "${HOME}/.agents/skills/dia/dia.mjs" ]]; then
        __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only skills" \
            "Dia (JS).app launcher exists" test -e "${HOME}/Applications/Dia (JS).app"
    fi
}
