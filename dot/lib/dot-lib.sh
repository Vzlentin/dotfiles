# Loads all dot libraries, components, and commands in dependency order.
# Expects DOT_ROOT and DOTFILES_DIR from dot/bin/dot.

SCRIPT_NAME="dot"
DOT_VERSION="1.0.0"
DOT_LIB_DIR="${DOT_ROOT}/lib"
DOT_COMMANDS_DIR="${DOT_ROOT}/commands"
HOME_DIR="${DOTFILES_DIR}/home"
PACKAGES_DIR="${DOT_PACKAGES_DIR:-${DOTFILES_DIR}/packages}"

# shellcheck source=output.sh
source "${DOT_LIB_DIR}/output.sh"
# shellcheck source=platform.sh
source "${DOT_LIB_DIR}/platform.sh"
# shellcheck source=download.sh
source "${DOT_LIB_DIR}/download.sh"
# shellcheck source=checkout.sh
source "${DOT_LIB_DIR}/checkout.sh"
# shellcheck source=defaults.sh
source "${DOT_LIB_DIR}/defaults.sh"
# shellcheck source=run-lock.sh
source "${DOT_LIB_DIR}/run-lock.sh"
# shellcheck source=registry.sh
source "${DOT_LIB_DIR}/registry.sh"
# shellcheck source=runner.sh
source "${DOT_LIB_DIR}/runner.sh"
# shellcheck source=dot-main.sh
source "${DOT_LIB_DIR}/dot-main.sh"

__load_components

for __dot_command_file in "${DOT_COMMANDS_DIR}"/*.sh; do
    [[ -f "$__dot_command_file" ]] || continue
    # shellcheck source=/dev/null
    source "$__dot_command_file"
done
unset __dot_command_file
