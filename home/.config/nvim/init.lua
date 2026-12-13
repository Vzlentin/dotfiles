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

require("config.lazy")
