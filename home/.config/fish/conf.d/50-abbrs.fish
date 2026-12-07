status is-interactive; or return

# Git abbreviations
abbr -a -- g git
abbr -a -- gs 'git status'
abbr -a -- ga 'git add'
abbr -a -- gc 'git commit'
abbr -a -- gcm 'git commit -m'
abbr -a -- gd 'git diff'
abbr -a -- gl 'git log --oneline --graph --decorate'
abbr -a -- gp 'git pull'
abbr -a -- gP 'git push'
abbr -a -- gco 'git checkout'

# Agents run without approval checks; `command <name>` runs them with checks
abbr -a -- claude 'claude --dangerously-skip-permissions'
abbr -a -- codex 'codex --dangerously-bypass-approvals-and-sandbox'
abbr -a -- agy 'agy --dangerously-skip-permissions'

# Listing and navigation
abbr -a -- ll 'ls -l'
abbr -a -- la 'ls -la'
abbr -a -- ... 'cd ../..'
abbr -a -- .... 'cd ../../..'

# Guarded aliases
if command -q nvim
    alias vim 'nvim'
end
if not command -q python; and command -q python3
    alias python 'python3'
end
if not command -q fd; and command -q fdfind
    alias fd 'fdfind'
end
alias grep 'grep --color=auto'

# Cross-platform clipboard helpers
if command -q pbcopy
    alias pbc 'pbcopy'
    alias pbp 'pbpaste'
else if set -q WAYLAND_DISPLAY; and command -q wl-copy
    alias pbc 'wl-copy'
    alias pbp 'wl-paste --no-newline'
else if command -q xclip
    alias pbc 'xclip -selection clipboard'
    alias pbp 'xclip -selection clipboard -o'
end
