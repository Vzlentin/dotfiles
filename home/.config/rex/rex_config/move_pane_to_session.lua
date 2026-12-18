-- Move the focused pane, still running, to another session as its own tab,
-- and follow it there. The server moves whole windows only, so a pane that
-- shares its window first moves into a new window: beside a placeholder
-- shell, which then closes.

local show_session = require("rex_config.show_session")
local view = require("rex_config.view")

local function pick_session(ctx)
    local listed = rex.call("session.list", {})
    local items = {}
    for _, sess in ipairs((listed and listed.sessions) or {}) do
        if sess.session_id ~= ctx.session_id then
            items[#items + 1] = { id = sess.session_id, title = sess.label or sess.session_id }
        end
    end
    if #items == 0 then
        error("no other session on this host", 0)
    end
    return rex.ui.pick({ title = "Move pane to session", items = items })
end

-- The ID of a window that holds only the pane.
local function isolate(ctx, window)
    if view.block_count(window) <= 1 then
        return window.window_id
    end
    local created, err = rex.session.new_window({
        layout = { block = { flavor = "com.superlogical.terminal.shell" } },
    })
    if not created then
        error(err, 0)
    end
    local placeholder = created.block_ids[1]
    local _, move_err = rex.session.move_block({ block_id = ctx.block_id, anchor_block_id = placeholder })
    rex.call("block.close", { session_id = ctx.session_id, block_id = placeholder })
    if move_err then
        error(move_err, 0)
    end
    return created.window_id
end

rex.action({
    name = "move_pane_to_session",
    title = "Move Pane to Session…",
    category = "Panes",
    keywords = "pane block move session send other workspace transfer",
    run = function(ctx)
        local target = pick_session(ctx)
        if not target then
            return
        end
        local window = view.window_of(rex.session.view({}), ctx.block_id)
        if not window then
            error("the focused pane is in no window", 0)
        end
        local window_id = isolate(ctx, window)
        -- rex.call: rex.session in Rex for Mac 1.0.1 has no transfer_window.
        local _, err = rex.call("session.transfer_window", {
            session_id = ctx.session_id,
            window_id = window_id,
            to_session_id = target,
            focus = true,
        })
        if err then
            error(err, 0)
        end
        show_session.select(ctx, ctx.server, target, window_id)
    end,
})
