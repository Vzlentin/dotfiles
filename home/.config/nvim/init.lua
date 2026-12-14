require("config.options")
require("config.keymaps")
require("config.autocmds")

-- Debian and Ubuntu apt packages are older; they get only the base settings above.
if vim.fn.has("nvim-0.12") == 0 then
    return
end

vim.o.winborder = "rounded"
vim.o.pumborder = "rounded"
vim.diagnostic.config({
    severity_sort = true,
    virtual_text = { current_line = false },
    virtual_lines = { current_line = true },
    float = { border = "rounded", source = true },
})

local ok_ui2, ui2 = pcall(require, "vim._core.ui2")
if ok_ui2 then
    ui2.enable()
end

if pcall(vim.cmd, "packadd nvim.undotree") then
    vim.keymap.set("n", "<leader>u", "<Cmd>Undotree<CR>", { desc = "Undo tree" })
end

require("config.statusline")
require("config.tabline")
require("config.lazy")
