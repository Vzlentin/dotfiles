-- Herdr-style key bindings: the ctrl+b prefix, then the same keys as
-- home/.config/herdr/config.toml. Rex's macOS defaults (cmd+enter, cmd+d,
-- cmd+t, ctrl+tab, ...) stay as they ship.
-- Custom actions and modes are defined in sibling rex_config/*.lua files.
-- ctrl+h/j/k/l pane navigation lives in smart_splits.lua.
-- Keys follow the French AZERTY layout and match unshifted keys, so digits
-- and symbols that need shift use physical [Code] names.

local P = "ctrl+b>"

-- Press the prefix twice to send a literal ctrl+b to the terminal.
rex.bind(P .. "ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Forward Option+Left/Right and Option+Backspace as Alt keys so Fish and Neovim
-- receive <M-Left>, <M-Right>, and <M-BS> consistently from either Option key.
rex.bind("alt+left", "pane.send_key", { key = "alt+left" })
rex.bind("alt+right", "pane.send_key", { key = "alt+right" })
rex.bind("alt+backspace", "pane.send_key", { key = "alt+backspace" })

-- Close the pane, or the tab with its last pane.
rex.bind("cmd+w", "close_pane_or_tab")

-- App
rex.bind(P .. "shift+,", "client.palette.toggle") -- AZERTY "?"
rex.bind(P .. "shift+r", "client.config.reload")
rex.bind(P .. "b", "client.sidebar.toggle")

-- Sessions (Herdr: workspaces)
rex.bind("ctrl+alt+k", "session.previous")
rex.bind("ctrl+alt+j", "session.next")
rex.bind(P .. "f", "session.switch")
rex.bind(P .. "shift+n", "session.new")
rex.bind(P .. "shift+w", "session.rename")
rex.bind("cmd+[Period]", "session.rename") -- AZERTY ":"
rex.bind(P .. "shift+d", "session.close")
for i = 1, 9 do
    rex.bind(P .. "shift+[Digit" .. i .. "]", "goto_session", { index = i })
end

-- Tabs
rex.bind(P .. "c", "client.tab.new")
rex.bind(P .. ",", "client.tab.rename")
rex.bind(P .. "p", "client.tab.previous")
rex.bind(P .. "n", "client.tab.next")
for i = 1, 9 do
    rex.bind(P .. "[Digit" .. i .. "]", "client.tab.goto", { index = i })
end
rex.bind(P .. "shift+x", "client.tab.close")

-- Panes
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
    rex.bind(P .. key, "pane.focus", { direction = direction })
    rex.bind(P .. "shift+" .. key, "pane.move", { direction = direction })
    rex.bind("ctrl+shift+" .. key, "pane.resize", { direction = direction })
    rex.bind("alt+" .. key, "swap_pane", { direction = direction })
end
rex.bind(P .. "tab", "client.navigate.back")
rex.bind(P .. "v", "pane.split", { direction = "right" })
rex.bind(P .. "-", "pane.split", { direction = "down" })
rex.bind(P .. "x", "close_pane_or_tab")
rex.bind(P .. "z", "pane.zoom")
rex.bind(P .. "r", "client.mode.enter", { name = "resize" })
rex.bind(P .. "[BracketLeft]", "pane.copy_mode.enter") -- AZERTY "^" key
rex.bind(P .. "shift+t", "pane.move_to_new_tab")
rex.bind(P .. "m", "pane.move_to_tab")
rex.bind(P .. "shift+m", "move_pane_to_session")

-- Agents and floating panes
rex.bind("ctrl+alt+h", "agent_previous")
rex.bind("ctrl+alt+l", "agent_next")
rex.bind("cmd+o", "focus_last_ping")
rex.bind(P .. "o", "focus_last_ping")
rex.bind(P .. "g", "floating_lazygit")
rex.bind(P .. "t", "pane.new_floating")
