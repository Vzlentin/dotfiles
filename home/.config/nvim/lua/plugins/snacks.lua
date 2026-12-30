local function focus_editor(picker)
    local cur_tab = vim.api.nvim_get_current_tabpage()
    local main = picker.main
    if main and vim.api.nvim_win_is_valid(main) and vim.api.nvim_win_get_tabpage(main) == cur_tab then
        vim.api.nvim_set_current_win(main)
        return
    end
    local fallback = require("config.tabline").tab_main_win(cur_tab)
    if fallback and vim.api.nvim_win_is_valid(fallback) then
        vim.api.nvim_set_current_win(fallback)
    end
end

local function focus_explorer()
    local picker = Snacks.picker.get({ source = "explorer" })[1]
    if not picker then
        Snacks.explorer()
    elseif picker:is_focused() then
        focus_editor(picker)
    else
        picker:focus()
    end
end

-- Moves the tree cursor to the clicked item. Returns nil if there is no item under the mouse.
local function clicked_item(picker)
    local mouse = vim.fn.getmousepos()
    -- A drag that starts in the tree can end in another window.
    if mouse.winid ~= picker.list.win.win then
        return
    end
    if vim.fn.mode():find("^[vV]") then
        -- A drag over more than one line selects files.
        if vim.fn.line("v") ~= mouse.line then
            return
        end
        vim.cmd("normal! \27")
    end
    local idx = picker.list:row2idx(mouse.line)
    local item = picker.list:get(idx)
    if item then
        picker.list:move(idx, true)
    end
    return item
end

local function open_clicked(picker)
    if clicked_item(picker) then
        picker:action("confirm")
    end
end

-- The first click already opened the item. A second toggle would close the folder again.
local function open_double_clicked(picker)
    local item = clicked_item(picker)
    if item and not item.dir then
        picker:action("confirm")
    end
end

local function open_tab_with_explorer(picker, item)
    if not item or item.dir then
        return
    end
    local cwd = picker:cwd()
    picker:action("tab")
    Snacks.explorer({ cwd = cwd, enter = false })
end

-- Like Snacks' explorer_yank, but each path is relative to the working directory.
local function yank_relative_paths(picker)
    if vim.fn.mode():find("^[vV]") then
        picker.list:select()
    end
    local paths = {}
    for _, item in ipairs(picker:selected({ fallback = true })) do
        table.insert(paths, vim.fn.fnamemodify(Snacks.picker.util.path(item), ":."))
    end
    picker.list:set_selected()
    vim.fn.setreg(vim.v.register or "+", table.concat(paths, "\n"), "l")
    Snacks.notify.info("Yanked " .. #paths .. " relative paths")
end

return {
    {
        "folke/snacks.nvim",
        lazy = false,
        priority = 1000,
        opts = {
            bigfile = { enabled = true },
            bufdelete = { enabled = true },
            explorer = { enabled = true },
            gitbrowse = { enabled = true },
            indent = { enabled = true },
            input = { enabled = true },
            notifier = { enabled = true, style = "compact" },
            picker = {
                enabled = true,
                sources = {
                    files = { hidden = true },
                    grep = { hidden = true },
                    diagnostics = { layout = { preset = "ivy" } },
                    explorer = {
                        hidden = true,
                        actions = {
                            focus_editor = focus_editor,
                            open_clicked = open_clicked,
                            open_double_clicked = open_double_clicked,
                            tab_with_explorer = open_tab_with_explorer,
                            yank_relative = yank_relative_paths,
                        },
                        win = {
                            input = {
                                keys = {
                                    ["<Esc>"] = { { "explorer_update", "focus_list" }, mode = { "n", "i" }, desc = "Clear filter" },
                                },
                            },
                            list = {
                                keys = {
                                    ["<Space>"] = "confirm",
                                    ["<Esc>"] = { "focus_editor", desc = "Focus editor" },
                                    ["<LeftRelease>"] = { "open_clicked", mode = { "n", "x" } },
                                    ["<2-LeftMouse>"] = function() end,
                                    ["<2-LeftRelease>"] = { "open_double_clicked", mode = { "n", "x" } },
                                    ["t"] = { "tab_with_explorer", desc = "Open in new tab" },
                                    ["v"] = { "edit_vsplit", desc = "Open in vertical split" },
                                    ["-"] = { "edit_split", desc = "Open in horizontal split" },
                                    ["y"] = { "yank_relative", mode = { "n", "x" }, desc = "Yank relative path" },
                                    ["Y"] = { "explorer_yank", mode = { "n", "x" }, desc = "Yank absolute path" },
                                    -- Let the global smart-splits maps move focus out of the tree.
                                    ["<c-j>"] = false,
                                    ["<c-k>"] = false,
                                },
                            },
                        },
                    },
                },
            },
            rename = { enabled = true },
            toggle = { enabled = true },
            words = { enabled = true },
        },
        init = function()
            vim.api.nvim_create_autocmd("User", {
                pattern = "OilActionsPost",
                callback = function(event)
                    for _, action in ipairs((event.data and event.data.actions) or {}) do
                        if action.type == "move" then
                            Snacks.rename.on_rename_file(action.src_url, action.dest_url)
                        end
                    end
                end,
            })
            vim.api.nvim_create_autocmd("TabEnter", {
                callback = function()
                    if not (Snacks and Snacks.picker) then
                        return
                    end
                    local cur_tab = vim.api.nvim_get_current_tabpage()
                    for _, picker in ipairs(Snacks.picker.get({ source = "explorer" })) do
                        if not picker.main
                            or not vim.api.nvim_win_is_valid(picker.main)
                            or vim.api.nvim_win_get_tabpage(picker.main) ~= cur_tab
                        then
                            local main = require("config.tabline").tab_main_win(cur_tab)
                            if main and vim.api.nvim_win_is_valid(main) then
                                picker.main = main
                            end
                        end
                    end
                end,
            })
        end,
        keys = {
            { "<leader>e", focus_explorer, desc = "Focus file tree" },
            { "<D-b>", function() Snacks.explorer() end, desc = "Toggle file tree" },
            { "<leader><space>", function() Snacks.picker.files() end, desc = "Find files" },
            { "<leader>/", function() Snacks.picker.grep() end, desc = "Search text" },
            { "<D-S-f>", function() Snacks.picker.grep() end, desc = "Search text" },
            { "<leader>ld", function() Snacks.picker.diagnostics() end, desc = "Problems" },
            { "<leader>,", function() Snacks.picker.buffers() end, desc = "Buffers" },
            { "<leader>:", function() Snacks.picker.command_history() end, desc = "Command history" },
            { "<leader>w", function() require("config.tabline").close_window_or_tab() end, desc = "Close split or tab" },
            { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete buffer" },
            { "<leader>W", function() require("config.tabline").close_tab() end, desc = "Close tab page" },
            { "<leader>og", function() Snacks.gitbrowse() end, mode = { "n", "v" }, desc = "Open in Git forge" },
            { "<leader>nh", function() Snacks.notifier.show_history() end, desc = "Notification history" },
            {
                "<leader>ih",
                function()
                    Snacks.toggle.inlay_hints():toggle()
                end,
                desc = "Toggle inlay hints",
            },
            {
                "<leader>td",
                function()
                    Snacks.toggle.diagnostics():toggle()
                end,
                desc = "Toggle diagnostics",
            },
            {
                "<leader>tw",
                function()
                    Snacks.toggle.option("wrap", { name = "Wrap" }):toggle()
                end,
                desc = "Toggle line wrap",
            },
            {
                "<leader>tr",
                function()
                    Snacks.toggle.option("relativenumber", { name = "Relative Numbers" }):toggle()
                end,
                desc = "Toggle relative numbers",
            },
        },
    },
}
