-- Close pane, or close the tab when closing its last pane.
-- Bound to cmd+w and ctrl+b x in rex_config/keymaps.lua.

local view = require("rex_config.view")

rex.action({
    name = "close_pane_or_tab",
    title = "Close Pane (or Tab if Last Pane)",
    category = "Panes",
    keywords = "close pane tab last",
    run = function(ctx)
        local current = rex.session.view({})
        local window = view.window_of(current, ctx.block_id) or view.active_window(current)
        if window and view.block_count(window) <= 1 then
            rex.client.queue("client.tab.close", {})
        else
            rex.client.queue("pane.close", {})
        end
    end,
})
