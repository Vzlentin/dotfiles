local function has_config(files)
    return function(_, ctx)
        return vim.fs.find(files, {
            path = ctx.filename,
            upward = true,
            stop = vim.uv.os_homedir(),
        })[1] ~= nil
    end
end

vim.api.nvim_create_user_command("ConformDisable", function(args)
    if args.bang then
        vim.b.disable_autoformat = true
    else
        vim.g.disable_autoformat = true
    end
end, { desc = "Disable format on save", bang = true })

vim.api.nvim_create_user_command("ConformEnable", function()
    vim.b.disable_autoformat = false
    vim.g.disable_autoformat = false
end, { desc = "Enable format on save" })

local function has_vite_plus_fmt(_, ctx)
    local found = vim.fs.find({ "vite.config.ts", "vite.config.js" }, {
        path = ctx.filename,
        upward = true,
        stop = vim.uv.os_homedir(),
    })[1]
    if not found then
        return false
    end
    local ok, lines = pcall(vim.fn.readfile, found)
    if not ok then
        return false
    end
    local text = table.concat(lines, "\n")
    return text:find("vite%-plus") ~= nil and text:find("fmt%s*:") ~= nil
end

local web_formatters = { "vp_fmt", "oxfmt", "biome", "prettierd", stop_after_first = true }

return {
    {
        "stevearc/conform.nvim",
        event = { "BufWritePre" },
        cmd = { "ConformInfo" },
        keys = {
            {
                "<leader>f",
                function()
                    require("conform").format({ async = true, timeout_ms = 500, lsp_format = "fallback" })
                end,
                desc = "Format buffer",
            },
        },
        opts = {
            notify_on_error = false,
            default_format_opts = {
                async = true,
                timeout_ms = 500,
                lsp_format = "fallback",
            },
            format_after_save = function(bufnr)
                if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
                    return
                end
                return {
                    async = true,
                    timeout_ms = 500,
                    lsp_format = "fallback",
                }
            end,
            formatters_by_ft = {
                python = { "ruff_organize_imports", "ruff_format" },
                javascript = web_formatters,
                javascriptreact = web_formatters,
                typescript = web_formatters,
                typescriptreact = web_formatters,
                json = { "vp_fmt", "biome", "prettierd", stop_after_first = true },
                jsonc = { "vp_fmt", "biome", "prettierd", stop_after_first = true },
                yaml = { "prettierd", stop_after_first = true },
                lua = { "stylua" },
                sh = { "shfmt" },
                bash = { "shfmt" },
            },
            formatters = {
                vp_fmt = {
                    command = function(self, ctx)
                        return require("conform.util").from_node_modules("vp")(self, ctx)
                    end,
                    args = { "fmt", "--stdin-filepath", "$FILENAME" },
                    stdin = true,
                    cwd = function(self, ctx)
                        return require("conform.util").root_file({ "vite.config.ts", "vite.config.js" })(self, ctx)
                    end,
                    condition = has_vite_plus_fmt,
                },
                oxfmt = {
                    condition = has_config({ ".oxfmtrc.json", ".oxfmtrc.jsonc" }),
                },
                biome = {
                    condition = has_config({ "biome.json", "biome.jsonc" }),
                },
                prettierd = {
                    condition = has_config({
                        ".prettierrc",
                        ".prettierrc.json",
                        ".prettierrc.js",
                        ".prettierrc.cjs",
                        ".prettierrc.mjs",
                        "prettier.config.js",
                        "prettier.config.cjs",
                        "prettier.config.mjs",
                    }),
                },
                stylua = {
                    condition = has_config({ "stylua.toml", ".stylua.toml" }),
                },
                shfmt = {
                    condition = has_config({ ".editorconfig" }),
                },
            },
        },
    },
}
