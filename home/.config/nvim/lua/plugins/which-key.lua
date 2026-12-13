return {
    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {
            spec = {
                { "<leader>b", group = "Buffer" },
                { "<leader>c", group = "Code / Copy" },
                { "<leader>g", group = "Git" },
                { "<leader>n", group = "Notifications" },
                { "<leader>o", group = "Open" },
                { "<leader>r", group = "Refactor" },
                { "<leader>s", group = "Symbols" },
                { "<leader>t", group = "Toggle / TypeScript" },
            },
        },
    },
}
