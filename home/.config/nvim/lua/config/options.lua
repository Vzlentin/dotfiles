vim.g.mapleader = ","
vim.g.maplocalleader = ","

-- Editing
vim.o.number = true
vim.o.cursorline = true
vim.o.cursorlineopt = "number"
vim.o.expandtab = true
vim.o.tabstop = 4
vim.o.softtabstop = 4
vim.o.shiftwidth = 4
vim.o.breakindent = true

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
vim.o.updatetime = 250
vim.opt.fillchars = { eob = " " }

-- Persistence and safety
vim.o.undofile = true
vim.o.confirm = true

-- Terminal and display
vim.o.shell = "/bin/sh"
vim.o.mouse = "a"
-- Yanks go through the terminal (OSC 52) to the clipboard of the device in use.
-- Pastes from outside come in with Cmd+V, so p reads the unnamed register.
local ok_osc52, osc52 = pcall(require, "vim.ui.clipboard.osc52")
if ok_osc52 then
    local function paste_unnamed()
        return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
    end
    vim.g.clipboard = {
        name = "OSC 52",
        copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
        paste = { ["+"] = paste_unnamed, ["*"] = paste_unnamed },
    }
    vim.o.clipboard = "unnamedplus"
end
vim.o.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
-- RGB colors from the dotfiles theme. The terminal still picks light or dark through 'background'.
vim.o.termguicolors = true
vim.cmd("colorscheme theme")
