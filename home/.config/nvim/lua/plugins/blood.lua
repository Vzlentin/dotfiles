return {
    {
        "anomalyco/blood",
        name = "blood.nvim",
        lazy = false,
        config = function(plugin)
            -- The Neovim files are in a subfolder. lazy.nvim has no option for one, and does not source its ftdetect.
            vim.opt.rtp:append(plugin.dir .. "/editors/nvim")
            vim.filetype.add({ extension = { blood = "blood" } })

            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("dotfiles-blood", { clear = true }),
                pattern = "blood",
                callback = function()
                    vim.wo[0][0].foldmethod = "expr"
                    vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
                    vim.wo[0][0].foldlevel = 99
                end,
            })
        end,
    },
}
