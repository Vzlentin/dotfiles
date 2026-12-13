local M = {}

local modes = {
    n = { "NORMAL", "StatusLineModeNormal" },
    no = { "O-PENDING", "StatusLineModeNormal" },
    nov = { "O-PENDING", "StatusLineModeNormal" },
    noV = { "O-PENDING", "StatusLineModeNormal" },
    ["no\22"] = { "O-PENDING", "StatusLineModeNormal" },
    niI = { "NORMAL", "StatusLineModeNormal" },
    niR = { "NORMAL", "StatusLineModeNormal" },
    niV = { "NORMAL", "StatusLineModeNormal" },
    nt = { "NORMAL", "StatusLineModeNormal" },
    v = { "VISUAL", "StatusLineModeVisual" },
    vs = { "VISUAL", "StatusLineModeVisual" },
    V = { "V-LINE", "StatusLineModeVisual" },
    Vs = { "V-LINE", "StatusLineModeVisual" },
    ["\22"] = { "V-BLOCK", "StatusLineModeVisual" },
    ["\22s"] = { "V-BLOCK", "StatusLineModeVisual" },
    s = { "SELECT", "StatusLineModeVisual" },
    S = { "S-LINE", "StatusLineModeVisual" },
    ["\19"] = { "S-BLOCK", "StatusLineModeVisual" },
    i = { "INSERT", "StatusLineModeInsert" },
    ic = { "INSERT", "StatusLineModeInsert" },
    ix = { "INSERT", "StatusLineModeInsert" },
    R = { "REPLACE", "StatusLineModeReplace" },
    Rc = { "REPLACE", "StatusLineModeReplace" },
    Rx = { "REPLACE", "StatusLineModeReplace" },
    Rv = { "V-REPLACE", "StatusLineModeReplace" },
    c = { "COMMAND", "StatusLineModeCommand" },
    cv = { "EX", "StatusLineModeCommand" },
    ce = { "EX", "StatusLineModeCommand" },
    r = { "PROMPT", "StatusLineModeCommand" },
    rm = { "MORE", "StatusLineModeCommand" },
    ["r?"] = { "CONFIRM", "StatusLineModeCommand" },
    ["!"] = { "SHELL", "StatusLineModeTerminal" },
    t = { "TERMINAL", "StatusLineModeTerminal" },
}

local function hl(group, text)
    if text == "" then
        return ""
    end
    return "%#" .. group .. "#" .. text .. "%#StatusLine#"
end

local function escape(text)
    return text:gsub("%%", "%%%%")
end

local function mode_segment()
    local code = vim.api.nvim_get_mode().mode
    local info = modes[code] or { code:upper(), "StatusLineModeNormal" }
    return hl(info[2], " " .. info[1] .. " ")
end

local function file_segment()
    local name = vim.api.nvim_buf_get_name(0)
    local path
    if name == "" then
        path = "[No Name]"
    else
        path = vim.fn.fnamemodify(name, ":~:.")
        if #path > 60 then
            path = vim.fn.pathshorten(path)
        end
    end

    local out = hl("StatusLineFile", escape(path))
    if vim.bo.modified then
        out = out .. " " .. hl("StatusLineModified", "●")
    end
    if vim.bo.readonly or not vim.bo.modifiable then
        out = out .. " " .. hl("StatusLineReadonly", "󰌾")
    end
    return out
end

local function git_segment()
    local gs = vim.b.gitsigns_status_dict
    if not gs or not gs.head or gs.head == "" then
        return ""
    end

    local parts = { hl("StatusLineGit", " " .. escape(gs.head)) }
    if (gs.added or 0) > 0 then
        parts[#parts + 1] = hl("StatusLineAdd", "+" .. gs.added)
    end
    if (gs.changed or 0) > 0 then
        parts[#parts + 1] = hl("StatusLineChange", "~" .. gs.changed)
    end
    if (gs.removed or 0) > 0 then
        parts[#parts + 1] = hl("StatusLineDelete", "-" .. gs.removed)
    end
    return table.concat(parts, " ")
end

local function diagnostics_segment()
    local counts = vim.diagnostic.count(0)
    local items = {
        { vim.diagnostic.severity.ERROR, "StatusLineDiagError", " " },
        { vim.diagnostic.severity.WARN, "StatusLineDiagWarn", " " },
        { vim.diagnostic.severity.INFO, "StatusLineDiagInfo", " " },
        { vim.diagnostic.severity.HINT, "StatusLineDiagHint", "󰌵 " },
    }
    local parts = {}
    for _, item in ipairs(items) do
        local n = counts[item[1]]
        if n and n > 0 then
            parts[#parts + 1] = hl(item[2], item[3] .. n)
        end
    end
    return table.concat(parts, " ")
end

local function progress_segment()
    if not (vim.ui and vim.ui.progress_status) then
        return ""
    end
    local status = vim.ui.progress_status()
    if not status or status == "" then
        return ""
    end
    return hl("StatusLineDim", "◐ " .. escape(status))
end

local function filetype_segment()
    local ft = vim.bo.filetype
    if ft == "" then
        return ""
    end
    local icon = ""
    local ok, icons = pcall(require, "mini.icons")
    if ok then
        local glyph = icons.get("filetype", ft)
        if glyph and glyph ~= "" then
            icon = glyph .. " "
        end
    end
    return hl("StatusLineDim", escape(icon .. ft))
end

local function location_segment()
    local line = vim.fn.line(".")
    local col = vim.fn.virtcol(".")
    local total = vim.fn.line("$")
    local pct = total > 0 and math.floor((line * 100) / total) or 0
    return hl("StatusLineDim", string.format("%d:%d  %d%%%%", line, col, pct))
end

local function join(parts)
    local non_empty = {}
    for _, part in ipairs(parts) do
        if part ~= "" then
            non_empty[#non_empty + 1] = part
        end
    end
    return table.concat(non_empty, "  ")
end

function M.render()
    local left = join({
        mode_segment(),
        file_segment(),
        git_segment(),
    })
    local right = join({
        progress_segment(),
        diagnostics_segment(),
        filetype_segment(),
        location_segment(),
    })
    return left .. "%=" .. right .. " "
end

vim.o.showmode = false
vim.o.statusline = "%!v:lua.require('config.statusline').render()"

local group = vim.api.nvim_create_augroup("dotfiles-statusline", { clear = true })
vim.api.nvim_create_autocmd({ "DiagnosticChanged", "LspProgress" }, {
    group = group,
    callback = function()
        vim.cmd("redrawstatus")
    end,
})
vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "GitSignsUpdate",
    callback = function()
        vim.cmd("redrawstatus")
    end,
})

return M
