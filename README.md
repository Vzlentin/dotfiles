# Dotfiles

Personal, XDG-oriented shell, editor, terminal, and coding-agent configuration managed with GNU Stow and the `dot` CLI.

## Install and manage

```sh
./dot/bin/dot init
```

`dot init` installs packages (Homebrew on macOS, apt on Debian and Ubuntu), links `home/` into `$HOME` with GNU Stow, links `~/.local/bin/dot`, configures Rex on macOS, installs Node and Python tools, installs public skills with `npx skills`, and checks the Fish shell setup. It is safe to rerun.

On a server without npm access, run `./dot/bin/dot init --minimal`. Minimal mode installs only core system packages, stows `home/`, and runs the Fish component.

The bootstrap does not install a browser. The `web-search` skill needs Chrome, Brave, Edge, or Chromium, or `WEB_SEARCH_BROWSER_BIN`.

### `dot` commands

| Command | Action |
| --- | --- |
| `./dot/bin/dot init` | Install and configure all components (supports `--minimal`, `--only`, `--skip`) |
| `dot update` | Pull repository updates and update installed components |
| `dot doctor` | Check installed tools, stowed links, Rex defaults, and Fish setup |
| `dot stow` | Restow `home/` into `$HOME` and refresh `~/.local/bin/dot` |
| `dot components` | List registered components and their OS and minimal flags |
| `dot benchmark-shell` | Measure interactive login startup time for Fish |

## Layout

GNU Stow links `home/` into `$HOME`. Shared directories (`.config`, `.config/git`, `.config/fish`, `.config/fish/conf.d`, `.config/herdr`, `.config/hunk`, `.local/bin`, `.agents/skills`, `.claude`, `.pi/agent`, `.pi/agent/extensions`, `.pi/agent/prompts`) remain real directories so untracked local files and tool-managed files coexist with stowed links. Ignore rules live in `home/.stow-local-ignore`.

| Path | Contents |
| --- | --- |
| `dot/` | `dot` CLI entrypoint (`dot/bin/dot`), commands, and component definitions |
| `packages/` | Homebrew `Brewfile` and Debian/Ubuntu `apt` package lists |
| `~/.config/fish/` | Fish configuration (`config.fish`, `conf.d/`, `functions/`) |
| `~/.config/rex/` | Rex Lua entrypoint (`init.lua`), modules (`rex_config/`), and `macos-defaults.conf` |
| `~/.config/` | bat, Ghostty, Git, Herdr, Hunk, Neovim, Starship, Workflows |
| `~/.local/bin/` | Helper scripts (`dot`, `ghme`, `theme-sync`) |
| `~/.claude/settings.json` | Claude Code settings |
| `~/.pi/agent/` | Pi settings, keybindings, prompts, and local extensions |
| `~/.agents/skills/` | Shared agent skills |
| `~/AGENTS.md` | Personal agent rules loaded in every directory under `$HOME` |

## Machine overrides

Fish defaults guard environment variables with `set -q`, so existing values always win. Put machine-specific environment variables, paths, secrets, and interactive helpers in `~/.config/fish/conf.d/local.fish`. Put local Git identity or overrides in `~/.config/git/config.local`. Neither file is tracked.

```fish
set -gx EDITOR nvim
```

## Shell

Fish shell with native autosuggestions and completions. Modular startup files live in `home/.config/fish/conf.d/` (`00-xdg.fish`, `10-paths.fish`, `20-vite-plus.fish`, `30-direnv.fish`, `40-starship.fish`, `50-abbrs.fish`), and autoloaded functions live in `home/.config/fish/functions/` (including Git worktree helpers `wt*`, `scratch`, `tempd`, `trash`, `bgr`, and `ghmepi`).

The `claude`, `codex`, and `agy` abbreviations expand to the same commands with approval checks disabled. Type `command claude`, `command codex`, or `command agy` to run them with approval checks.

## Rex

`home/.config/rex/init.lua` loads modular Lua files from `home/.config/rex/rex_config/`:

- `keymaps.lua`: Herdr-style `ctrl+b` prefix bindings that match `home/.config/herdr/config.toml` (`p`/`n`/`1-9` tabs, `f` session picker, `shift+1-9` sessions, `h/j/k/l` focus, `shift+h/j/k/l` move, `v`/`-` split, `z` zoom, `r` resize mode, `o` last unread agent ping, `g` floating `lazygit`, `t` floating shell), `ctrl+alt+h/l` agents, `ctrl+alt+k/j` sessions, `cmd+o` last unread agent ping, and `cmd+w` close pane or tab, on top of Rex's macOS defaults
- `agents.lua`, `agent_nav.lua`, `close_pane_or_tab.lua`, `focus_last_ping.lua`, `floating_lazygit.lua`, `goto_session.lua`, and `resize_mode.lua`: custom pane, session, and agent actions plus resize mode
- `smart_splits.lua`: `ctrl+h/j/k/l` pane navigation that hands off to Vim or Neovim when it is in the foreground

`home/.config/rex/macos-defaults.conf` declares `com.superlogical.rex` macOS defaults (including `Workspace.terminalOptionKeyBehavior = leftActsAsAlt`, `Workspace.showsKeySequenceHints = true`, and `rex.client.remoteControl = true`). Run `dot init --only rex` to apply defaults, run `rex config check`, and reload a running Rex server. Relaunch Rex after defaults change.

## Coding agents

`home/.pi/agent/` is the global [Pi](https://pi.dev/) configuration. Local extensions under `home/.pi/agent/extensions/`:

- `clear.ts`: `/clear` command
- `env-autocomplete.ts`: `$NAME` environment-variable path completion
- `minimal-footer/`: compact status footer
- `nested-skills.ts`: `.agents/skills/` discovery up the directory tree (deepest skill wins)
- `git-interceptor.ts`: sets non-interactive Git editor variables and blocks `--no-verify`
- `continue-after-compaction.ts`: resumes the active task automatically after compaction
- `pi-cloak/`: masks configured secret patterns from `home/.pi/agent/cloak.json` when tools read files
- `git-browse/`: `/gitbrowse` command to open the current repository or file on its Git forge
- `vc/`: `/vc` command and `ctrl+shift+y` shortcut to move through the blocks of agent messages and copy one

[mux](https://github.com/Vzlentin/mux) brings `/retrofork` and the `ctrl+g` prompt editor as a Pi package. The `mux` component of `dot` installs its command and its skills, `multiplexer` and `retro`.

[recall](https://github.com/Vzlentin/recall) searches the sessions of all agents. The `recall` component of `dot` installs its command, and its hooks in Pi, Claude Code and Antigravity.

Run `pi update --extensions` to update packages listed in `settings.json`. `10-paths.fish` puts Pi's managed launcher (`~/.pi/agent/bin`) on `PATH` after `~/.local/bin`.

Herdr reports Pi state through its own extension. `herdr integration install pi` writes it to `~/.pi/agent/extensions/` outside this repository.

`home/.agents/skills/` holds private [Agent Skills](https://agentskills.io/) and local forks. The `skills` component installs public skills with `npx skills` (`show-me`, `artifacts`, `writing-pr`, and `dia` on macOS from [Vzlentin/skills](https://github.com/Vzlentin/skills), plus `librarian` and `better-github-skill`). It also links the skills in `CLAUDE_SKILLS` (`dot/lib/components/skills.sh`) into `~/.claude/skills/`, because Claude Code does not read `~/.agents/skills/`. Existing skills stay untouched. Use `/skill:<name>` to load a skill explicitly.

The Ghostty theme files are the single source of truth for colors: `theme = light:desert-light,dark:desert-dark` in `home/.config/ghostty/config`, with the themes under `home/.config/ghostty/themes/`. Pi (`theme = "system"`), Bat (`--theme=ansi`), Hunk (`theme = "terminal"`), and Starship follow the terminal palette. `theme-sync` copies the themes to the tools that need them: Herdr's custom themes (Pi `system` colors), Neovim's `lua/theme_colors.lua`, a Windows Terminal fragment on WSL that sets the schemes on every profile, and Rex on macOS. `dot init` and `dot update` run it (component `theme`). After a theme change, run `theme-sync` and commit the generated files.

## Neovim

`home/.config/nvim/init.lua` loads base settings from `lua/config/` and plugin specs from `lua/plugins/`, managed by `lazy.nvim` and pinned in `home/.config/nvim/lazy-lock.json`. `colors/theme.lua` uses RGB colors from the dotfiles theme (`lua/theme_colors.lua`, written by `theme-sync`), so its bars and panels match Herdr. The terminal picks light or dark through `background`. Yanks go to the clipboard of the device in use through the terminal (OSC 52), on macOS, Linux, WSL, over SSH and in Rex on the iPad. To paste from outside Neovim, use `Cmd+V`: `p` reads Neovim's own register.

`mason.nvim` and `mason-tool-installer.nvim` install language servers and formatters automatically: `ty` and `ruff` (Python), `vtsls`, `oxlint`, and `biome` (TypeScript and JavaScript), `rust_analyzer` with Clippy (Rust), `bashls`, `jsonls`, `yamlls` (with `schemastore.nvim`), `taplo` (TOML), and `lua_ls` (with `lazydev.nvim`). `blink.cmp` handles completion and signature help, `conform.nvim` formats on save (toggle with `:ConformDisable` / `:ConformEnable`), and `ts-error-translator.nvim` and `tsc.nvim` cover TypeScript diagnostics and type-checking. `cloak.nvim` masks secret values in `.env*` and `*.vars*` files.

| Key | Action |
| --- | --- |
| `Ctrl+h/j/k/l` | Move between Neovim windows and Herdr or Rex panes (`smart-splits.nvim`) |
| `-` | Open parent directory (`oil.nvim`) |
| `Space e` / `Cmd+B` | File tree (`H` hidden, `I` ignored) |
| `Space Space` | Find files |
| `Space /` | Search text |
| `Space sr` | Search and replace across project (`grug-far.nvim`) |
| `Space ,` | Switch buffers |
| `gd` / `gr` / `gi` / `gy` | LSP definition, references, implementations, type definition (`gd` follows links in Markdown) |
| `K` / `Space rn` / `Space ca` | Hover docs, rename symbol, code action |
| `Space ss` / `Space sS` | Document / workspace symbols |
| `]d` / `[d`, `]e` / `[e` | Next / previous diagnostic or error |
| `Space d` / `Space cd` / `Space cp` | Line diagnostics float, copy line diagnostics, copy relative file path |
| `Space f` | Format buffer (`conform.nvim`) |
| `Space ih` / `Space td` | Toggle inlay hints / diagnostics |
| `Space tc` | Run project-wide `tsc --noEmit` (`tsc.nvim`) |
| `]c` / `[c`, `Space gs/gr/gp/gb` | Next / previous Git hunk, stage, reset, preview, blame (`gitsigns.nvim`) |
| `Space gd` / `Space gh` | Open Git diff view / file history (`diffview.nvim`) |
| `Space og` / `Space bd` | Open in Git forge / delete buffer (`snacks.nvim`) |
| `Space u` | Toggle undo tree (`nvim.undotree`) |
| `Space m` | Toggle Markdown rendering (`render-markdown.nvim`) |

## Add a dotfile

Put the file under `home/` at its path relative to `$HOME`, then run `dot stow`. Prefer the XDG path under `.config/` when the application supports it.
