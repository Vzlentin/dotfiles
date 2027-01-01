local wanted = {
    "bash",
    "blood",
    "css",
    "diff",
    "dockerfile",
    "html",
    "javascript",
    "json",
    "lua",
    "markdown",
    "markdown_inline",
    "python",
    "rust",
    "toml",
    "tsx",
    "typescript",
    "vimdoc",
    "yaml",
}

local function textobject(query)
    return function()
        require("nvim-treesitter-textobjects.select").select_textobject(query, "textobjects")
    end
end

local function move(method, query)
    return function()
        require("nvim-treesitter-textobjects.move")[method](query, "textobjects")
    end
end

return {
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        lazy = false,
        build = ":TSUpdate",
        config = function()
            -- nvim-treesitter does not list Blood. It reloads its parser list before each install.
            vim.api.nvim_create_autocmd("User", {
                group = vim.api.nvim_create_augroup("dotfiles-treesitter", { clear = true }),
                pattern = "TSUpdate",
                callback = function()
                    require("nvim-treesitter.parsers").blood = {
                        install_info = { url = "https://github.com/anomalyco/tree-sitter-blood" },
                    }
                end,
            })
            if vim.fn.executable("tree-sitter") ~= 1 then
                return
            end
            local ts = require("nvim-treesitter")
            local installed = {}
            for _, lang in ipairs(ts.get_installed()) do
                installed[lang] = true
            end
            local missing = vim.tbl_filter(function(lang)
                return not installed[lang]
            end, wanted)
            if #missing > 0 then
                ts.install(missing)
            end
        end,
    },
    {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        event = "VeryLazy",
        dependencies = { "nvim-treesitter/nvim-treesitter" },
        config = function()
            require("nvim-treesitter-textobjects").setup({
                select = { lookahead = true },
                move = { set_jumps = true },
            })

            vim.keymap.set({ "x", "o" }, "af", textobject("@function.outer"), { desc = "Outer function" })
            vim.keymap.set({ "x", "o" }, "if", textobject("@function.inner"), { desc = "Inner function" })
            vim.keymap.set({ "x", "o" }, "ac", textobject("@class.outer"), { desc = "Outer class" })
            vim.keymap.set({ "x", "o" }, "ic", textobject("@class.inner"), { desc = "Inner class" })
            vim.keymap.set({ "x", "o" }, "aa", textobject("@parameter.outer"), { desc = "Outer parameter" })
            vim.keymap.set({ "x", "o" }, "ia", textobject("@parameter.inner"), { desc = "Inner parameter" })
            vim.keymap.set({ "x", "o" }, "ao", textobject("@block.outer"), { desc = "Outer block" })
            vim.keymap.set({ "x", "o" }, "io", textobject("@block.inner"), { desc = "Inner block" })

            vim.keymap.set({ "n", "x", "o" }, "]m", move("goto_next_start", "@function.outer"), { desc = "Next function" })
            vim.keymap.set({ "n", "x", "o" }, "[m", move("goto_previous_start", "@function.outer"), { desc = "Previous function" })
            vim.keymap.set({ "n", "x", "o" }, "]M", move("goto_next_end", "@function.outer"), { desc = "Next function end" })
            vim.keymap.set({ "n", "x", "o" }, "[M", move("goto_previous_end", "@function.outer"), { desc = "Previous function end" })
            vim.keymap.set({ "n", "x", "o" }, "]o", move("goto_next_start", "@block.inner"), { desc = "Next block" })
            vim.keymap.set({ "n", "x", "o" }, "[o", move("goto_previous_start", "@block.inner"), { desc = "Previous block" })
        end,
    },
}
