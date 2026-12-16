local function focus_explorer()
    local picker = Snacks.picker.get({ source = "explorer" })[1]
    if not picker then
        Snacks.explorer()
        return
    end
    if picker:is_focused() then
        local main = picker.main
        if main and vim.api.nvim_win_is_valid(main) then
            vim.api.nvim_set_current_win(main)
            return
        end
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if vim.api.nvim_win_get_config(win).relative == "" then
                local buf = vim.api.nvim_win_get_buf(win)
                if vim.bo[buf].buftype == "" and vim.bo[buf].buflisted then
                    vim.api.nvim_set_current_win(win)
                    return
                end
            end
        end
    else
        picker:focus()
    end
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
                    explorer = {
                        hidden = true,
                        win = {
                            list = {
                                keys = {
                                    ["<Space>"] = "confirm",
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
        end,
        keys = {
            { "<leader>e", focus_explorer, desc = "Focus file tree" },
            { "<D-b>", function() Snacks.explorer() end, desc = "Toggle file tree" },
            { "<leader><space>", function() Snacks.picker.files() end, desc = "Find files" },
            { "<leader>/", function() Snacks.picker.grep() end, desc = "Search text" },
            { "<leader>,", function() Snacks.picker.buffers() end, desc = "Buffers" },
            { "<leader>:", function() Snacks.picker.command_history() end, desc = "Command history" },
            { "<leader>w", function() Snacks.bufdelete() end, desc = "Close buffer" },
            { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete buffer" },
            { "<leader>W", "<Cmd>tabclose<CR>", desc = "Close tab page" },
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
