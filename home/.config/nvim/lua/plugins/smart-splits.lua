local function navigate_horizontal(dir, delta)
    local tabline = require("config.tabline")
    if not tabline.is_float(0) then
        local cur_nr = vim.fn.winnr()
        local target_nr = vim.fn.winnr(dir)
        if target_nr ~= cur_nr then
            local target_win = vim.fn.win_getid(target_nr)
            if not tabline.is_explorer_win(target_win) then
                vim.api.nvim_set_current_win(target_win)
                return
            end
        end
        if tabline.step(delta) then
            return
        end
    end
    if delta < 0 then
        require("smart-splits").move_cursor_left()
    else
        require("smart-splits").move_cursor_right()
    end
end

return {
    {
        "smart-splits-nvim/smart-splits.nvim",
        version = "^3.0.0",
        dependencies = {
            { "rawnly/smart-splits-backend-rex", main = "smart-splits-backend-rex", opts = {} },
        },
        opts = {
            move = { at_edge = "stop" },
            mux = {
                -- Herdr first: its panes inherit REX_BLOCK when it runs inside Rex.
                backend = { "smart-splits-backend-herdr", "smart-splits-backend-rex" },
            },
        },
        keys = {
            {
                "<C-h>",
                function()
                    navigate_horizontal("h", -1)
                end,
                desc = "Navigate left (split/tab/mux)",
            },
            { "<C-j>", function() require("smart-splits").move_cursor_down() end, desc = "Navigate down (Vim/mux)" },
            { "<C-k>", function() require("smart-splits").move_cursor_up() end, desc = "Navigate up (Vim/mux)" },
            {
                "<C-l>",
                function()
                    navigate_horizontal("l", 1)
                end,
                desc = "Navigate right (split/tab/mux)",
            },
        },
    },
}
