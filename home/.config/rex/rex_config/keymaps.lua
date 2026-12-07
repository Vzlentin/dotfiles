-- Key bindings built around the ctrl+b prefix.
-- Custom actions and modes are defined in sibling rex_config/*.lua files.

local P = "ctrl+b>"

-- Forward ctrl+b to the active pane when pressed twice after the prefix.
rex.bind(P .. "ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- App and sessions
rex.bind("ctrl+alt+k", "session.previous")
rex.bind("ctrl+alt+up", "session.previous")
rex.bind("ctrl+alt+j", "session.next")
rex.bind("ctrl+alt+down", "session.next")

rex.bind(P .. "f", "session.switch")
rex.bind(P .. "shift+/", "client.palette.toggle")
rex.bind(P .. "r", "client.config.reload")
rex.bind(P .. "b", "client.sidebar.toggle")
rex.bind(P .. "shift+n", "session.new")
rex.bind(P .. "shift+w", "session.rename")

-- Tabs
rex.bind(P .. "c", "client.tab.new")
rex.bind(P .. ",", "client.tab.rename")
rex.bind(P .. "p", "client.tab.previous")
rex.bind(P .. "n", "client.tab.next")
for i = 1, 9 do
    rex.bind(P .. i, "client.tab.goto", { index = i })
end
rex.bind(P .. "shift+x", "client.tab.close")

-- Panes
rex.bind(P .. "/", "pane.split", { direction = "right" })
rex.bind(P .. "enter", "pane.split", { direction = "down" })
rex.bind(P .. "x", "close_pane_or_tab")
rex.bind(P .. "m", "pane.zoom")

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
    rex.bind(P .. "shift+" .. key, "pane.move", { direction = direction })
end

rex.bind(P .. "tab", "pane.focus_next")
rex.bind(P .. "shift+tab", "pane.focus_previous")
rex.bind(P .. "v", "client.find.open")
rex.bind(P .. "shift+r", "client.mode.enter", { name = "resize" })
