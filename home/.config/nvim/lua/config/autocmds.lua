local group = vim.api.nvim_create_augroup("dotfiles", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(args)
        pcall(vim.treesitter.start, args.buf)
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "markdown",
    callback = function()
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true
        vim.opt_local.breakindent = true
        vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { buffer = true, expr = true })
        vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { buffer = true, expr = true })
        pcall(vim.keymap.del, "n", "<CR>", { buffer = true })
    end,
})

vim.api.nvim_create_autocmd("OptionSet", {
    group = group,
    pattern = "background",
    callback = function()
        if vim.g.colors_name == "terminal" then
            vim.cmd("colorscheme terminal")
        end
    end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
    group = group,
    callback = function()
        if vim.hl and vim.hl.hl_op then
            vim.hl.hl_op({ timeout = 200 })
        elseif vim.hl and vim.hl.on_yank then
            vim.hl.on_yank({ timeout = 200 })
        elseif vim.highlight and vim.highlight.on_yank then
            vim.highlight.on_yank({ timeout = 200 })
        end
    end,
})
