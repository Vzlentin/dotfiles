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
                backend = { "smart-splits-backend-rex" },
            },
        },
        keys = {
            {
                "<C-h>",
                function()
                    if not require("config.tabline").step(-1) then
                        require("smart-splits").move_cursor_left()
                    end
                end,
                desc = "Navigate left (tab/Vim/mux)",
            },
            { "<C-j>", function() require("smart-splits").move_cursor_down() end, desc = "Navigate down (Vim/mux)" },
            { "<C-k>", function() require("smart-splits").move_cursor_up() end, desc = "Navigate up (Vim/mux)" },
            {
                "<C-l>",
                function()
                    if not require("config.tabline").step(1) then
                        require("smart-splits").move_cursor_right()
                    end
                end,
                desc = "Navigate right (tab/Vim/mux)",
            },
        },
    },
}
