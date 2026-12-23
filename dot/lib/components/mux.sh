# mux and its skills. Runs after skills, which removes the copies that npx skills made of them.

__define_component mux all optional no "mux"

component_mux_install() {
    __install_checkout mux
}

component_mux_update() {
    __update_checkout mux
}

component_mux_check() {
    local item
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only mux" "mux is installed" __command_exists mux
    for item in multiplexer retro; do
        __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only mux" \
            "Skill '${item}' is installed" test -e "${HOME}/.agents/skills/${item}/SKILL.md"
    done
}
