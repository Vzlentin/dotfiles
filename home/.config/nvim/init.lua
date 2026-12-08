vim.g.mapleader = " "

-- Editing
vim.o.number = true
vim.o.cursorline = true
vim.o.cursorlineopt = "number"
vim.o.expandtab = true
vim.o.tabstop = 4
vim.o.softtabstop = 4
vim.o.shiftwidth = 4

-- Search
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.inccommand = "split"

-- Windows and context
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.scrolloff = 4
vim.o.sidescrolloff = 4
vim.o.signcolumn = "yes"
vim.o.laststatus = 3
vim.opt.fillchars = { eob = " " }

-- Persistence and safety
vim.o.undofile = true
vim.o.confirm = true

-- Terminal and display
vim.o.shell = "/bin/sh"
vim.o.mouse = "a"
if vim.fn.has("mac") == 1 then
    vim.o.clipboard = "unnamedplus"
elseif vim.fn.has("wsl") == 1 then
    if vim.fn.executable("win32yank.exe") == 1 then
        vim.o.clipboard = "unnamedplus"
    elseif vim.fn.has("nvim-0.10") == 1 then
        local osc52 = require("vim.ui.clipboard.osc52")
        vim.g.clipboard = {
            name = "OSC 52",
            copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
            paste = { ["+"] = osc52.paste("+"), ["*"] = osc52.paste("*") },
        }
        vim.o.clipboard = "unnamedplus"
    end
elseif ((vim.env.WAYLAND_DISPLAY or "") ~= "" and vim.fn.executable("wl-copy") == 1)
    or ((vim.env.DISPLAY or "") ~= "" and (vim.fn.executable("xclip") == 1 or vim.fn.executable("xsel") == 1))
then
    vim.o.clipboard = "unnamedplus"
end
vim.o.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
-- Palette indexes instead of RGB, so colors come from the terminal theme.
vim.o.termguicolors = false
vim.cmd("colorscheme terminal")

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

local group = vim.api.nvim_create_augroup("dotfiles", {})

vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function() pcall(vim.treesitter.start) end,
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

-- Debian and Ubuntu apt packages are older; they get only the settings above.
if vim.fn.has("nvim-0.12") == 0 then
    return
end

vim.o.winborder = "rounded"
vim.o.pumborder = "rounded"
vim.diagnostic.config({ virtual_text = true })

-- Completion from open buffers as you type; Tab and Shift+Tab move in the menu.
vim.o.autocomplete = true
vim.o.complete = ".^5,w^5,b^5,u^5"
vim.o.completeopt = "menuone,noselect,popup"
vim.keymap.set("i", "<Tab>", function() return vim.fn.pumvisible() == 1 and "<C-n>" or "<Tab>" end, { expr = true })
vim.keymap.set("i", "<S-Tab>", function() return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>" end, { expr = true })

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
    local out = vim.fn.system({
        "git", "clone", "--filter=blob:none", "--branch=stable",
        "https://github.com/folke/lazy.nvim.git", lazypath,
    })
    if vim.v.shell_error ~= 0 then
        vim.notify("Cannot clone lazy.nvim:\n" .. out, vim.log.levels.WARN)
        return
    end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
    {
        "nvim-treesitter/nvim-treesitter",
        lazy = false,
        build = ":TSUpdate",
        config = function()
            if vim.fn.executable("tree-sitter") ~= 1 then
                return
            end
            local ts = require("nvim-treesitter")
            local wanted = {
                "bash", "json", "markdown", "markdown_inline", "python", "toml", "typescript", "yaml",
            }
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
        "folke/snacks.nvim",
        lazy = false,
        priority = 1000,
        opts = {
            explorer = { enabled = true },
            picker = {
                enabled = true,
                sources = { explorer = { hidden = true } },
            },
        },
        keys = {
            { "<leader>e", function() Snacks.explorer() end, desc = "File tree" },
            { "<D-b>", function() Snacks.explorer() end, desc = "File tree" },
            { "<leader><space>", function() Snacks.picker.files() end, desc = "Find files" },
            { "<leader>/", function() Snacks.picker.grep() end, desc = "Search text" },
            { "<leader>,", function() Snacks.picker.buffers() end, desc = "Buffers" },
        },
    },
    { "nvim-mini/mini.icons", lazy = true, opts = {} },
    { "lewis6991/gitsigns.nvim", opts = {} },
    {
        "smart-splits-nvim/smart-splits.nvim",
        version = "^3.0.0",
        dependencies = {
            { "rawnly/smart-splits-backend-rex", main = "smart-splits-backend-rex", opts = {} },
        },
        opts = {
            move = { at_edge = "stop" },
            mux = {
                backend = { "smart-splits-backend-rex" },
            },
        },
        keys = {
            { "<C-h>", function() require("smart-splits").move_cursor_left() end, desc = "Navigate left (Vim/mux)" },
            { "<C-j>", function() require("smart-splits").move_cursor_down() end, desc = "Navigate down (Vim/mux)" },
            { "<C-k>", function() require("smart-splits").move_cursor_up() end, desc = "Navigate up (Vim/mux)" },
            { "<C-l>", function() require("smart-splits").move_cursor_right() end, desc = "Navigate right (Vim/mux)" },
        },
    },
    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {
            spec = {
                { "<leader>g", group = "Git" },
            },
        },
    },
    {
        "sindrets/diffview.nvim",
        cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
        keys = {
            { "<leader>gd", "<Cmd>DiffviewOpen<CR>", desc = "Diffview open" },
            { "<leader>gh", "<Cmd>DiffviewFileHistory %<CR>", desc = "File git history" },
        },
    },
    {
        "stevearc/oil.nvim",
        dependencies = { "nvim-mini/mini.icons" },
        opts = {
            view_options = { show_hidden = true },
        },
        keys = {
            { "-", "<Cmd>Oil<CR>", desc = "Open parent directory" },
        },
    },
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
        config = function()
            pcall(vim.keymap.del, "n", "<CR>", { buffer = true })
        end,
        keys = {
            { "gd", function() require("follow-md-links").follow_link() end, ft = "markdown", desc = "Follow link" },
        },
    },
}, {
    install = { colorscheme = { "terminal" } },
    rocks = { enabled = false },
    ui = { border = "rounded" },
})

if vim.fn.executable("ruff") == 1 then
    vim.lsp.config("ruff", {
        cmd = { "ruff", "server" },
        filetypes = { "python" },
        root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml", ".git" },
    })
    vim.lsp.enable("ruff")
end

vim.keymap.set("n", "<leader>f", vim.lsp.buf.format, { desc = "Format" })
