return {
    { "nvim-mini/mini.icons", lazy = true, opts = {} },
    {
        "stevearc/oil.nvim",
        dependencies = { "nvim-mini/mini.icons" },
        opts = {
            view_options = { show_hidden = true },
        },
        keys = {
            { "-", "<Cmd>Oil<CR>", desc = "Open parent directory" },
        },
    },
}
