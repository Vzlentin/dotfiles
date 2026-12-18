-- Lookups in a session.view result: windows, their layers, and their blocks.

local M = {}

-- Every block of every window, in view order, as { window = ..., block = ... }.
function M.blocks(view)
    local entries = {}
    for _, window in ipairs((view and view.windows) or {}) do
        for _, layer in ipairs(window.layers or {}) do
            for _, block in ipairs(layer.blocks or {}) do
                entries[#entries + 1] = { window = window, block = block }
            end
        end
    end
    return entries
end

function M.window_of(view, block_id)
    for _, entry in ipairs(M.blocks(view)) do
        if entry.block.block_id == block_id then
            return entry.window
        end
    end
end

function M.active_window(view)
    for _, window in ipairs((view and view.windows) or {}) do
        if window.window_id == view.active_window_id then
            return window
        end
    end
end

-- Blocks in the window, floating layers included.
function M.block_count(window)
    local count = 0
    for _, layer in ipairs(window.layers or {}) do
        count = count + #(layer.blocks or {})
    end
    return count
end

return M
