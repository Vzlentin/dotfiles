# recall, with its hooks in Pi, Claude Code and Antigravity.

__define_component recall all optional no "recall"

component_recall_install() {
    __install_checkout recall
}

component_recall_update() {
    __update_checkout recall
}

component_recall_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only recall" "recall is installed" __command_exists recall
}
