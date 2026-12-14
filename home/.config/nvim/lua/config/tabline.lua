local M = {}

local function escape(text)
    return text:gsub("%%", "%%%%")
end

local function is_normal_win(win)
    if not vim.api.nvim_win_is_valid(win) then
        return false
    end
    if vim.api.nvim_win_get_config(win).relative ~= "" then
        return false
    end
    local buf = vim.api.nvim_win_get_buf(win)
    return vim.bo[buf].buftype == "" and vim.bo[buf].buflisted
end

local function is_empty_unnamed(buf)
    if vim.api.nvim_buf_get_name(buf) ~= "" or vim.bo[buf].modified then
        return false
    end
    if vim.api.nvim_buf_line_count(buf) > 1 then
        return false
    end
    local first = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
    return first == nil or first == ""
end

local function listed_buffers()
    local bufs = {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_valid(buf)
            and vim.bo[buf].buflisted
            and vim.bo[buf].buftype == ""
            and not is_empty_unnamed(buf)
        then
            bufs[#bufs + 1] = buf
        end
    end
    return bufs
end

local function active_buffer()
    local cur = vim.api.nvim_get_current_win()
    if is_normal_win(cur) then
        return vim.api.nvim_get_current_buf()
    end
    local alt = vim.fn.win_getid(vim.fn.winnr("#"))
    if alt ~= 0 and is_normal_win(alt) then
        return vim.api.nvim_win_get_buf(alt)
    end
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if is_normal_win(win) then
            return vim.api.nvim_win_get_buf(win)
        end
    end
    return nil
end

local function target_normal_win()
    local cur = vim.api.nvim_get_current_win()
    if is_normal_win(cur) then
        return cur
    end
    local alt = vim.fn.win_getid(vim.fn.winnr("#"))
    if alt ~= 0 and is_normal_win(alt) then
        return alt
    end
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if is_normal_win(win) then
            return win
        end
    end
    return nil
end

local function left_sidebar_width()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_get_config(win).relative == "" then
            local pos = vim.api.nvim_win_get_position(win)
            if pos[2] == 0 then
                local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
                if ft == "snacks_layout_box" or ft == "snacks_picker_list" or ft == "snacks_picker_input" then
                    return vim.api.nvim_win_get_width(win)
                end
            end
        end
    end
    return 0
end

local function file_icon(name)
    if name == "" then
        return ""
    end
    local ok, icons = pcall(require, "mini.icons")
    if not ok then
        return ""
    end
    local glyph = icons.get("file", name)
    if glyph and glyph ~= "" then
        return glyph .. " "
    end
    return ""
end

local function build_labels(bufs)
    local tails = {}
    local counts = {}
    for _, buf in ipairs(bufs) do
        local name = vim.api.nvim_buf_get_name(buf)
        local tail = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":t")
        tails[buf] = tail
        counts[tail] = (counts[tail] or 0) + 1
    end

    local labels = {}
    for _, buf in ipairs(bufs) do
        local tail = tails[buf]
        if counts[tail] > 1 then
            local name = vim.api.nvim_buf_get_name(buf)
            local parent = vim.fn.fnamemodify(name, ":h:t")
            labels[buf] = parent ~= "" and (parent .. "/" .. tail) or tail
        else
            labels[buf] = tail
        end
    end
    return labels
end

function M.click(bufnr, _clicks, button, _mods)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end
    if button == "m" then
        if Snacks and Snacks.bufdelete then
            Snacks.bufdelete(bufnr)
        else
            pcall(vim.api.nvim_buf_delete, bufnr, {})
        end
        return
    end
    if button == "l" then
        local win = target_normal_win()
        if win then
            vim.api.nvim_set_current_win(win)
            vim.api.nvim_set_current_buf(bufnr)
        end
    end
end

function M.step(delta)
    if not is_normal_win(0) then
        return false
    end
    local bufs = listed_buffers()
    if #bufs <= 1 then
        return false
    end
    local cur = vim.api.nvim_get_current_buf()
    local idx
    for i, buf in ipairs(bufs) do
        if buf == cur then
            idx = i
            break
        end
    end
    if not idx then
        return false
    end
    local next_idx = idx + delta
    if next_idx < 1 or next_idx > #bufs then
        return false
    end
    vim.api.nvim_set_current_buf(bufs[next_idx])
    return true
end

function M.cycle(delta)
    if not is_normal_win(0) then
        return
    end
    local bufs = listed_buffers()
    if #bufs <= 1 then
        return
    end
    local cur = vim.api.nvim_get_current_buf()
    local idx = 1
    for i, buf in ipairs(bufs) do
        if buf == cur then
            idx = i
            break
        end
    end
    local next_idx = ((idx - 1 + delta) % #bufs) + 1
    vim.api.nvim_set_current_buf(bufs[next_idx])
end

function M.render()
    local parts = {}
    local used = 0

    local sidebar = left_sidebar_width()
    if sidebar > 0 then
        parts[#parts + 1] = "%#TabLineFill#" .. string.rep(" ", sidebar) .. "%#TabLineSeparator#│"
        used = sidebar + 1
    end

    local bufs = listed_buffers()
    if #bufs == 0 then
        parts[#parts + 1] = "%#TabLineFill#%="
        return table.concat(parts)
    end

    local active = active_buffer()
    local labels = build_labels(bufs)

    local items = {}
    local active_idx = 1
    local total_width = 0

    for i, buf in ipairs(bufs) do
        local is_active = buf == active
        if is_active then
            active_idx = i
        end
        local name = vim.api.nvim_buf_get_name(buf)
        local icon = file_icon(name)
        local label = labels[buf]
        local modified = vim.bo[buf].modified

        local hl_base = is_active and "%#TabLineSel#" or "%#TabLine#"
        local hl_mod = is_active and "%#TabLineSelModified#" or "%#TabLineModified#"

        local plain = " " .. icon .. label .. (modified and " ●" or "") .. " "
        local text = hl_base
            .. " "
            .. escape(icon .. label)
            .. (modified and (" " .. hl_mod .. "●" .. hl_base) or "")
            .. " "

        local clickable = "%" .. buf .. "@v:lua.require'config.tabline'.click@" .. text .. "%X"
        local width = vim.fn.strdisplaywidth(plain)
        items[i] = { str = clickable, width = width }
        total_width = total_width + width
    end

    local avail = math.max(vim.o.columns - used, 10)
    local first, last = 1, #items

    if total_width > avail then
        -- Reserve room for left/right overflow indicators.
        local budget = math.max(avail - 4, items[active_idx].width)
        first, last = active_idx, active_idx
        local width = items[active_idx].width
        while true do
            local grew = false
            if last < #items and width + items[last + 1].width <= budget then
                last = last + 1
                width = width + items[last].width
                grew = true
            end
            if first > 1 and width + items[first - 1].width <= budget then
                first = first - 1
                width = width + items[first].width
                grew = true
            end
            if not grew then
                break
            end
        end
    end

    if first > 1 then
        parts[#parts + 1] = "%#TabLine#‹ "
    end
    for i = first, last do
        parts[#parts + 1] = items[i].str
    end
    if last < #items then
        parts[#parts + 1] = "%#TabLine# ›"
    end

    parts[#parts + 1] = "%#TabLineFill#%="
    return table.concat(parts)
end

vim.o.showtabline = 2
vim.o.tabline = "%!v:lua.require('config.tabline').render()"

vim.keymap.set("n", "H", function()
    M.cycle(-1)
end, { desc = "Previous tab" })
vim.keymap.set("n", "L", function()
    M.cycle(1)
end, { desc = "Next tab" })

local group = vim.api.nvim_create_augroup("dotfiles-tabline", { clear = true })
vim.api.nvim_create_autocmd({ "BufWritePost", "WinResized" }, {
    group = group,
    callback = function()
        vim.cmd("redrawtabline")
    end,
})

return M
