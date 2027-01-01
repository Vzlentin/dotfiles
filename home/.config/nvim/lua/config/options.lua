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
-- Sessions skip windows without a file, such as the file tree.
vim.opt.sessionoptions:remove("blank")
vim.o.undofile = true
vim.o.confirm = true

-- Terminal and display
vim.o.shell = "/bin/sh"
vim.o.mouse = "a"
-- Yanks go through the terminal (OSC 52) to the clipboard of the device in use, such as an iPad on a Mac session.
-- Terminals do not give the clipboard back, so p needs another source: the Mac clipboard, or the last copy on a server.
local ok_osc52, osc52 = pcall(require, "vim.ui.clipboard.osc52")
if ok_osc52 then
    local is_mac = vim.fn.has("mac") == 1
    local send = osc52.copy("+")
    local last_copy = { {}, "v" }
    local function copy(lines, regtype)
        last_copy = { lines, regtype }
        send(lines)
        if is_mac then
            vim.fn.system({ "env", "-u", "LC_ALL", "LC_CTYPE=UTF-8", "pbcopy" }, lines)
        end
    end
    local function paste_last_copy()
        return last_copy
    end
    local paste = is_mac and { "env", "-u", "LC_ALL", "LC_CTYPE=UTF-8", "pbpaste" } or paste_last_copy
    vim.g.clipboard = {
        name = "OSC 52",
        copy = { ["+"] = copy, ["*"] = copy },
        paste = { ["+"] = paste, ["*"] = paste },
    }
    vim.o.clipboard = "unnamedplus"
end
vim.o.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
-- RGB colors from the dotfiles theme. The terminal still picks light or dark through 'background'.
vim.o.termguicolors = true
vim.cmd("colorscheme theme")
