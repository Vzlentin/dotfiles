# XDG base directories and tool environment defaults.
# Guarded with `set -q` so existing caller or direnv overrides always win.

set -q XDG_CONFIG_HOME; or set -gx XDG_CONFIG_HOME "$HOME/.config"
set -q XDG_CACHE_HOME; or set -gx XDG_CACHE_HOME "$HOME/.cache"
set -q XDG_DATA_HOME; or set -gx XDG_DATA_HOME "$HOME/.local/share"
set -q XDG_STATE_HOME; or set -gx XDG_STATE_HOME "$HOME/.local/state"
set -q SHELL_SESSIONS_DISABLE; or set -gx SHELL_SESSIONS_DISABLE 1

set -q AZURE_CONFIG_DIR; or set -gx AZURE_CONFIG_DIR "$XDG_CONFIG_HOME/azure"
set -q BUN_INSTALL_CACHE_DIR; or set -gx BUN_INSTALL_CACHE_DIR "$XDG_CACHE_HOME/bun"
set -q DOCKER_CONFIG; or set -gx DOCKER_CONFIG "$XDG_CONFIG_HOME/docker"
set -q IPYTHONDIR; or set -gx IPYTHONDIR "$XDG_CONFIG_HOME/ipython"
set -q JUPYTER_CONFIG_DIR; or set -gx JUPYTER_CONFIG_DIR "$XDG_CONFIG_HOME/jupyter"
set -q JUPYTER_DATA_DIR; or set -gx JUPYTER_DATA_DIR "$XDG_DATA_HOME/jupyter"
set -q KUBECONFIG; or set -gx KUBECONFIG "$XDG_CONFIG_HOME/kube/config"
set -q MPLCONFIGDIR; or set -gx MPLCONFIGDIR "$XDG_CACHE_HOME/matplotlib"
set -q NODE_REPL_HISTORY; or set -gx NODE_REPL_HISTORY "$XDG_STATE_HOME/node/repl_history"
set -q NPM_CONFIG_CACHE; or set -gx NPM_CONFIG_CACHE "$XDG_CACHE_HOME/npm"
set -q NPM_CONFIG_PREFIX; or set -gx NPM_CONFIG_PREFIX "$HOME/.local"
set -q NPM_CONFIG_USERCONFIG; or set -gx NPM_CONFIG_USERCONFIG "$XDG_CONFIG_HOME/npm/npmrc"
set -q PYTHON_HISTORY; or set -gx PYTHON_HISTORY "$XDG_STATE_HOME/python/history"
set -q LESSHISTFILE; or set -gx LESSHISTFILE "$XDG_STATE_HOME/less/history"
set -q CHECKPOINT_DISABLE; or set -gx CHECKPOINT_DISABLE 1
set -q PI_CACHE_RETENTION; or set -gx PI_CACHE_RETENTION long
