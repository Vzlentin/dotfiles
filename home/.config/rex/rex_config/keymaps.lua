-- Direct macOS-native key bindings built on top of Rex's Cmd defaults.
-- Custom actions and modes are defined in sibling rex_config/*.lua files.
-- cmd+b stays unbound so Neovim receives <D-b> for its file tree.

-- Forward Option+Left/Right and Option+Backspace as Alt keys so Fish and Neovim
-- receive <M-Left>, <M-Right>, and <M-BS> consistently from either Option key.
rex.bind("alt+left", "pane.send_key", { key = "alt+left" })
rex.bind("alt+right", "pane.send_key", { key = "alt+right" })
rex.bind("alt+backspace", "pane.send_key", { key = "alt+backspace" })

-- Spatial navigation: ctrl+hjkl moves panes/Neovim (smart_splits.lua),
-- shift+cmd+h/l moves tabs, shift+cmd+k/j moves sessions.
rex.bind("shift+cmd+h", "client.tab.previous")
rex.bind("shift+cmd+l", "client.tab.next")
rex.bind("shift+cmd+k", "session.previous")
rex.bind("shift+cmd+j", "session.next")

-- Agent activity and focus history
rex.bind("cmd+o", "focus_last_ping")
rex.bind("shift+cmd+o", "pane.view_activity")
rex.bind("cmd+j", "client.navigate.back")
rex.bind("cmd+i", "client.navigate.forward")

-- Panes, tabs, and floating overlays
rex.bind("cmd+w", "close_pane_or_tab")
rex.bind("shift+cmd+r", "client.mode.enter", { name = "resize" })
rex.bind("shift+cmd+e", "pane.move_to_new_tab")
rex.bind("shift+cmd+m", "pane.move_to_tab")
rex.bind("cmd+s", "pane.new_floating")
rex.bind("cmd+l", "floating_lazygit")
rex.bind("cmd+e", "client.tab.rename")
rex.bind("shift+cmd+b", "client.sidebar.toggle")
