return {
    {
        "dmmulroy/ts-error-translator.nvim",
        ft = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
        opts = {},
    },
    {
        "dmmulroy/tsc.nvim",
        cmd = { "TSC" },
        ft = { "typescript", "typescriptreact" },
        keys = {
            { "<leader>tc", "<Cmd>TSC<CR>", desc = "Run tsc" },
        },
        opts = {
            auto_open_qflist = true,
            pretty_errors = false,
            flags = {
                noEmit = true,
                pretty = "false",
            },
        },
    },
}
