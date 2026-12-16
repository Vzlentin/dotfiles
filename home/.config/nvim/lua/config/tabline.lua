local M = {}

local function escape(text)
    return text:gsub("%%", "%%%%")
end

function M.is_float(win)
    return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_config(win).relative ~= ""
end

function M.is_explorer_win(win)
    if not vim.api.nvim_win_is_valid(win) then
        return false
    end
    if vim.w[win].snacks_layout then
        return true
    end
    local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
    return ft == "snacks_layout_box" or ft == "snacks_picker_list" or ft == "snacks_picker_input"
end

function M.is_content_win(win)
    return vim.api.nvim_win_is_valid(win) and not M.is_float(win) and not M.is_explorer_win(win)
end

function M.content_wins(tab)
    local wins = {}
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
        if M.is_content_win(win) then
            wins[#wins + 1] = win
        end
    end
    return wins
end

function M.tab_main_win(tab)
    local active = vim.api.nvim_tabpage_get_win(tab)
    if M.is_content_win(active) then
        return active
    end
    if tab == vim.api.nvim_get_current_tabpage() then
        local alt = vim.fn.win_getid(vim.fn.winnr("#"))
        if alt ~= 0 and M.is_content_win(alt) then
            return alt
        end
    end
    local wins = M.content_wins(tab)
    return wins[1] or active
end

local function left_sidebar_width()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if not M.is_float(win) then
            local pos = vim.api.nvim_win_get_position(win)
            if pos[2] == 0 and M.is_explorer_win(win) then
                return vim.api.nvim_win_get_width(win)
            end
        end
    end
    return 0
end

local function close_tab_explorers(tab)
    if not (Snacks and Snacks.picker) then
        return
    end
    for _, picker in ipairs(Snacks.picker.get({ source = "explorer", tab = false })) do
        if picker.layout and picker.layout:valid() then
            local root_win = picker.layout.root and picker.layout.root.win
            if root_win and vim.api.nvim_win_is_valid(root_win) and vim.api.nvim_win_get_tabpage(root_win) == tab then
                picker:close()
            end
        end
    end
end

function M.close_tab(tab)
    tab = tab or vim.api.nvim_get_current_tabpage()
    if not vim.api.nvim_tabpage_is_valid(tab) then
        return
    end
    if #vim.api.nvim_list_tabpages() > 1 then
        close_tab_explorers(tab)
        if vim.api.nvim_tabpage_is_valid(tab) and #vim.api.nvim_list_tabpages() > 1 then
            pcall(vim.cmd, vim.api.nvim_tabpage_get_number(tab) .. "tabclose")
        end
        return
    end
    local win = M.tab_main_win(tab)
    local buf = win and vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) or nil
    if Snacks and Snacks.bufdelete then
        Snacks.bufdelete(buf)
    elseif buf and vim.api.nvim_buf_is_valid(buf) then
        pcall(vim.api.nvim_buf_delete, buf, {})
    end
end

function M.close_window_or_tab()
    local cur = vim.api.nvim_get_current_win()
    if M.is_float(cur) then
        pcall(vim.api.nvim_win_close, cur, false)
        return
    end
    if M.is_explorer_win(cur) then
        local picker = Snacks and Snacks.picker and Snacks.picker.get({ source = "explorer" })[1]
        if picker then
            picker:close()
        else
            pcall(vim.cmd, "close")
        end
        return
    end
    if #M.content_wins(0) > 1 then
        pcall(vim.cmd, "close")
    else
        M.close_tab(vim.api.nvim_get_current_tabpage())
    end
end

local function buf_display_path(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    if vim.bo[buf].filetype == "oil" then
        local dir = name:gsub("^oil://", ""):gsub("/+$", "")
        return dir, true
    end
    return name, false
end

local function buf_icon(buf)
    local path, is_dir = buf_display_path(buf)
    if path == "" then
        return ""
    end
    local ok, icons = pcall(require, "mini.icons")
    if not ok then
        return ""
    end
    local glyph = icons.get(is_dir and "directory" or "file", path)
    if glyph and glyph ~= "" then
        return glyph .. " "
    end
    return ""
end

local function build_labels(tabs, main_bufs)
    local tails = {}
    local counts = {}
    local paths = {}
    for _, tab in ipairs(tabs) do
        local buf = main_bufs[tab]
        local path, is_dir = buf_display_path(buf)
        paths[tab] = path
        local tail
        if path == "" then
            tail = "[No Name]"
        else
            tail = vim.fn.fnamemodify(path, ":t")
            if tail == "" then
                tail = path
            end
            if is_dir then
                tail = tail .. "/"
            end
        end
        tails[tab] = tail
        counts[tail] = (counts[tail] or 0) + 1
    end

    local labels = {}
    for _, tab in ipairs(tabs) do
        local tail = tails[tab]
        if counts[tail] > 1 then
            local parent = vim.fn.fnamemodify(paths[tab], ":h:t")
            labels[tab] = parent ~= "" and (parent .. "/" .. tail) or tail
        else
            labels[tab] = tail
        end
    end
    return labels
end

local function tab_is_modified(tab)
    for _, win in ipairs(M.content_wins(tab)) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].modified then
            return true
        end
    end
    return false
end

function M.click(tab, _clicks, button, _mods)
    if not vim.api.nvim_tabpage_is_valid(tab) then
        return
    end
    if button == "m" then
        M.close_tab(tab)
        return
    end
    if button == "l" then
        vim.api.nvim_set_current_tabpage(tab)
    end
end

function M.step(delta)
    if not M.is_content_win(0) then
        return false
    end
    local tabs = vim.api.nvim_list_tabpages()
    if #tabs <= 1 then
        return false
    end
    local cur = vim.api.nvim_get_current_tabpage()
    local idx
    for i, tab in ipairs(tabs) do
        if tab == cur then
            idx = i
            break
        end
    end
    if not idx then
        return false
    end
    local next_idx = idx + delta
    if next_idx < 1 or next_idx > #tabs then
        return false
    end
    vim.api.nvim_set_current_tabpage(tabs[next_idx])
    return true
end

function M.render()
    local parts = {}
    local used = 0

    local sidebar = left_sidebar_width()
    if sidebar > 0 then
        parts[#parts + 1] = "%#TabLineFill#" .. string.rep(" ", sidebar) .. "%#TabLineSeparator#│"
        used = sidebar + 1
    end

    local tabs = vim.api.nvim_list_tabpages()
    if #tabs == 0 then
        parts[#parts + 1] = "%#TabLineFill#%="
        return table.concat(parts)
    end

    local active_tab = vim.api.nvim_get_current_tabpage()
    local main_bufs = {}
    for _, tab in ipairs(tabs) do
        local win = M.tab_main_win(tab)
        main_bufs[tab] = vim.api.nvim_win_get_buf(win)
    end

    local labels = build_labels(tabs, main_bufs)

    local items = {}
    local active_idx = 1
    local total_width = 0

    for i, tab in ipairs(tabs) do
        local is_active = tab == active_tab
        if is_active then
            active_idx = i
        end
        local buf = main_bufs[tab]
        local icon = buf_icon(buf)
        local label = labels[tab]
        local splits = #M.content_wins(tab)
        local split_badge = splits > 1 and (" [" .. splits .. "]") or ""
        local modified = tab_is_modified(tab)

        local hl_base = is_active and "%#TabLineSel#" or "%#TabLine#"
        local hl_mod = is_active and "%#TabLineSelModified#" or "%#TabLineModified#"

        local plain = " " .. icon .. label .. split_badge .. (modified and " ●" or "") .. " "
        local text = hl_base
            .. " "
            .. escape(icon .. label .. split_badge)
            .. (modified and (" " .. hl_mod .. "●" .. hl_base) or "")
            .. " "

        local clickable = "%" .. tab .. "@v:lua.require'config.tabline'.click@" .. text .. "%X"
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

local group = vim.api.nvim_create_augroup("dotfiles-tabline", { clear = true })
vim.api.nvim_create_autocmd({ "BufWritePost", "WinResized", "TabNewEntered", "TabClosed", "WinClosed" }, {
    group = group,
    callback = function()
        vim.cmd("redrawtabline")
    end,
})

return M
