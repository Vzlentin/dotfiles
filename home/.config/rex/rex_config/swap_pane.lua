-- Swap the focused pane with its neighbour in a direction, and keep focus on it.
-- Bound to alt+h/j/k/l in rex_config/keymaps.lua.

local view = require("rex_config.view")

rex.action({
    name = "swap_pane",
    title = "Swap Pane in Direction",
    category = "Panes",
    keywords = "swap pane direction",
    args = { direction = "string" },
    run = function(ctx, args)
        local source = ctx.block_id
        rex.session.focus_direction({ direction = args.direction })
        local active = view.active_window(rex.session.view({}))
        local target = active and active.focused_block_id
        if not source or not target or target == source then
            return
        end
        rex.session.swap_blocks({ block_id = source, other_block_id = target })
        rex.session.focus_block({ block_id = source })
    end,
})
