return {
    {
        "MeanderingProgrammer/render-markdown.nvim",
        ft = "markdown",
        opts = {
            enabled = false,
            sign = { enabled = false },
            code = {
                border = "thin",
                language_border = "─",
                above = "─",
                below = "─",
                left_pad = 2,
            },
        },
        keys = {
            { "<leader>m", "<Cmd>RenderMarkdown toggle<CR>", ft = "markdown", desc = "Render markdown" },
        },
    },
    {
        "jghauser/follow-md-links.nvim",
        ft = "markdown",
        config = function()
            pcall(vim.keymap.del, "n", "<CR>", { buffer = true })
        end,
        keys = {
            { "gd", function() require("follow-md-links").follow_link() end, ft = "markdown", desc = "Follow link" },
        },
    },
}
