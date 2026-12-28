return {
    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {
            spec = {
                { "<leader>b", group = "Buffer" },
                { "<leader>c", group = "Code / Copy" },
                { "<leader>g", group = "Git" },
                { "<leader>i", group = "Inlay hints" },
                { "<leader>l", group = "Lists / Diagnostics" },
                { "<leader>n", group = "Notifications" },
                { "<leader>o", group = "Open" },
                { "<leader>r", group = "Refactor" },
                { "<leader>s", group = "Search / Symbols" },
                { "<leader>t", group = "Toggle / TypeScript" },
                { "<leader>x", group = "Debug" },
            },
        },
    },
}
