vim.keymap.set("n", "<Esc>", "<Cmd>nohlsearch<CR>", { silent = true })

-- Option+Left/Right move by word, like b and e. Shift adds a selection.
-- Rex and Ghostty send Option as Alt, so Option+Left arrives as <M-Left>.
local moves = {
    ["<M-Left>"] = "b", ["<M-Right>"] = "e",
    ["<S-Left>"] = "h", ["<S-Right>"] = "l", ["<S-Up>"] = "k", ["<S-Down>"] = "j",
    ["<M-S-Left>"] = "b", ["<M-S-Right>"] = "e",
}
for key, motion in pairs(moves) do
    local select = key:find("S%-") ~= nil
    vim.keymap.set("n", key, (select and "v" or "") .. motion)
    vim.keymap.set("x", key, motion)
    vim.keymap.set("i", key, "<C-o>" .. (select and "v" or "") .. motion)
end
-- In Insert mode, the cursor goes after the word end, not on it.
vim.keymap.set("i", "<M-Right>", "<C-o>e<Right>")
-- macOS word and line editing across Insert and Command-line modes.
vim.keymap.set("c", "<M-Left>", "<S-Left>")
vim.keymap.set("c", "<M-Right>", "<S-Right>")
vim.keymap.set({ "i", "c" }, "<M-BS>", "<C-w>")
vim.keymap.set("i", "<C-u>", "<C-g>u<C-u>")
vim.keymap.set("i", "<D-BS>", "<C-g>u<C-u>")
vim.keymap.set("c", "<D-BS>", "<C-u>")

-- Keep visual selection when indenting or moving lines.
vim.keymap.set("x", "<", "<gv", { desc = "Indent left" })
vim.keymap.set("x", ">", ">gv", { desc = "Indent right" })
vim.keymap.set("x", "<M-j>", ":m '>+1<CR>gv=gv", { silent = true, desc = "Move selection down" })
vim.keymap.set("x", "<M-k>", ":m '<-2<CR>gv=gv", { silent = true, desc = "Move selection up" })
vim.keymap.set("x", "<leader>p", '"_dP', { desc = "Paste without overwriting register" })

-- Diagnostics
local function jump_diagnostic(count, severity)
    return function()
        local ok, diag = pcall(vim.diagnostic.jump, { count = count, severity = severity, float = false })
        if ok and diag then
            vim.cmd("normal! zz")
        end
    end
end

vim.keymap.set("n", "]d", jump_diagnostic(1), { desc = "Next diagnostic" })
vim.keymap.set("n", "[d", jump_diagnostic(-1), { desc = "Previous diagnostic" })
vim.keymap.set("n", "]e", jump_diagnostic(1, vim.diagnostic.severity.ERROR), { desc = "Next error" })
vim.keymap.set("n", "[e", jump_diagnostic(-1, vim.diagnostic.severity.ERROR), { desc = "Previous error" })
vim.keymap.set("n", "<leader>d", function()
    vim.diagnostic.open_float({ border = "rounded", source = true })
end, { desc = "Line diagnostics" })
vim.keymap.set("n", "<leader>ld", vim.diagnostic.setqflist, { desc = "Diagnostics to quickfix" })

vim.keymap.set("n", "<leader>cd", function()
    local line = vim.api.nvim_win_get_cursor(0)[1] - 1
    local diags = vim.diagnostic.get(0, { lnum = line })
    if #diags == 0 then
        vim.notify("No diagnostics on current line", vim.log.levels.INFO)
        return
    end
    local lines = vim.tbl_map(function(d)
        local source = d.source and ("[" .. d.source .. "] ") or ""
        return source .. d.message
    end, diags)
    vim.fn.setreg("+", table.concat(lines, "\n"))
    vim.notify("Copied " .. #diags .. " diagnostic(s)", vim.log.levels.INFO)
end, { desc = "Copy line diagnostics" })

vim.keymap.set("n", "<leader>cp", function()
    local path = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":.")
    if path == "" then
        return
    end
    vim.fn.setreg("+", path)
    vim.notify("Copied path: " .. path, vim.log.levels.INFO)
end, { desc = "Copy relative file path" })
