local function in_project(path)
    return function()
        return (vim.fs.root(0, { "workspace.blood", "package.blood" }) or vim.fn.getcwd()) .. path
    end
end

return {
    {
        "mfussenegger/nvim-dap",
        keys = {
            { "<leader>xb", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
            { "<leader>xc", function() require("dap").continue() end, desc = "Start or continue" },
            { "<leader>xn", function() require("dap").step_over() end, desc = "Step over" },
            { "<leader>xi", function() require("dap").step_into() end, desc = "Step into" },
            { "<leader>xo", function() require("dap").step_out() end, desc = "Step out" },
            { "<leader>xr", function() require("dap").repl.toggle() end, desc = "Debugger console" },
            { "<leader>xq", function() require("dap").terminate() end, desc = "Stop debugging" },
            {
                "<leader>xs",
                function()
                    local widgets = require("dap.ui.widgets")
                    widgets.centered_float(widgets.scopes)
                end,
                desc = "Variables",
            },
        },
        config = function()
            local dap = require("dap")
            dap.adapters.codelldb = { type = "executable", command = "codelldb" }
            dap.configurations.blood = {
                {
                    name = "Python script that calls Blood",
                    type = "codelldb",
                    request = "launch",
                    program = in_project("/.venv/bin/python"),
                    args = function()
                        return { vim.fn.input("Script: ", "", "file") }
                    end,
                    cwd = in_project(""),
                },
                {
                    name = "Blood program",
                    type = "codelldb",
                    request = "launch",
                    program = function()
                        return vim.fn.fnamemodify(vim.fn.input("Program: ", "", "file"), ":p")
                    end,
                    cwd = in_project(""),
                },
            }
        end,
    },
}
