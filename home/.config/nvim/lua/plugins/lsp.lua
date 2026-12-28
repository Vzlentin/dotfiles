local function map_lsp_keybinds(bufnr)
    local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
    end

    map("n", "gd", function() Snacks.picker.lsp_definitions() end, "Go to definition")
    map("n", "gr", function() Snacks.picker.lsp_references() end, "References")
    map("n", "gi", function() Snacks.picker.lsp_implementations() end, "Implementations")
    map("n", "gy", function() Snacks.picker.lsp_type_definitions() end, "Type definition")
    map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    map("n", "K", vim.lsp.buf.hover, "Hover docs")
    map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
    map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("n", "<leader>cf", function()
        vim.lsp.buf.code_action({ context = { only = { "source.fixAll" }, diagnostics = {} }, apply = true })
    end, "Fix all")
    map("n", "<leader>ss", function() Snacks.picker.lsp_symbols() end, "Document symbols")
    map("n", "<leader>sS", function() Snacks.picker.lsp_workspace_symbols() end, "Workspace symbols")
end

return {
    {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = {
            library = {
                { path = "${3rd}/luv/library", words = { "vim%.uv" } },
            },
        },
    },
    {
        "mason-org/mason.nvim",
        opts = { ui = { border = "rounded" } },
    },
    {
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        dependencies = {
            "mason-org/mason.nvim",
            { "mason-org/mason-lspconfig.nvim", opts = { automatic_enable = false } },
        },
        opts = function()
            local ensure_installed = {
                "ty",
                "vtsls",
                "oxlint",
                "biome",
                "bashls",
                "jsonls",
                "yamlls",
                "taplo",
                "lua_ls",
                "prettierd",
                "stylua",
                "shfmt",
                "shellcheck",
                "codelldb",
            }
            -- Prefer system ruff (uv) and rust-analyzer (rustup) when already installed.
            if vim.fn.executable("ruff") ~= 1 then
                table.insert(ensure_installed, "ruff")
            end
            if vim.fn.executable("rust-analyzer") ~= 1 then
                table.insert(ensure_installed, "rust_analyzer")
            end
            return {
                ensure_installed = ensure_installed,
                run_on_start = true,
                start_delay = 2000,
                debounce_hours = 12,
            }
        end,
    },
    { "b0o/schemastore.nvim", lazy = true },
    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        cmd = { "LspInfo" },
        dependencies = {
            "b0o/schemastore.nvim",
        },
        config = function()
            -- Clear Neovim's built-in gr* LSP defaults so buffer-local `gr` does not wait for timeoutlen.
            for _, lhs in ipairs({ "gra", "gri", "grn", "grr", "grt", "grx" }) do
                pcall(vim.keymap.del, "n", lhs)
            end
            pcall(vim.keymap.del, "x", "gra")

            local schemastore = require("schemastore")

            local ts_inlay_hints = {
                parameterNames = { enabled = "literals" },
                parameterTypes = { enabled = true },
                variableTypes = { enabled = true },
                propertyDeclarationTypes = { enabled = true },
                functionLikeReturnTypes = { enabled = true },
                enumMemberValues = { enabled = true },
            }

            local servers = {
                blood = {
                    cmd = { "blood", "lsp" },
                    filetypes = { "blood" },
                    -- Nested lists rank the markers: workspace members attach at the workspace root.
                    root_markers = { { "workspace.blood" }, { "package.blood" }, { ".git" } },
                    workspace_required = true,
                },
                ty = {},
                ruff = {},
                vtsls = {
                    settings = {
                        vtsls = { autoUseWorkspaceTsdk = true },
                        typescript = {
                            updateImportsOnFileMove = { enabled = "always" },
                            inlayHints = ts_inlay_hints,
                        },
                        javascript = {
                            updateImportsOnFileMove = { enabled = "always" },
                            inlayHints = ts_inlay_hints,
                        },
                    },
                },
                oxlint = { workspace_required = true },
                biome = {},
                rust_analyzer = {
                    settings = {
                        ["rust-analyzer"] = {
                            check = { command = "clippy" },
                        },
                    },
                },
                bashls = {},
                jsonls = {
                    settings = {
                        json = {
                            schemas = schemastore.json.schemas(),
                            validate = { enable = true },
                        },
                    },
                },
                yamlls = {
                    settings = {
                        yaml = {
                            schemaStore = { enable = false, url = "" },
                            schemas = schemastore.yaml.schemas(),
                        },
                    },
                },
                taplo = {},
                lua_ls = {
                    settings = {
                        Lua = {
                            runtime = { version = "LuaJIT" },
                            workspace = { checkThirdParty = false },
                            telemetry = { enabled = false },
                        },
                    },
                },
            }

            local capabilities = vim.lsp.protocol.make_client_capabilities()
            local has_blink, blink = pcall(require, "blink.cmp")
            if has_blink then
                capabilities = blink.get_lsp_capabilities(capabilities)
            end

            vim.api.nvim_create_autocmd("LspAttach", {
                group = vim.api.nvim_create_augroup("dotfiles-lsp", { clear = true }),
                callback = function(event)
                    local bufnr = event.buf
                    local bufname = vim.api.nvim_buf_get_name(bufnr)
                    if bufname == "" or bufname:match("^diffview://") then
                        vim.schedule(function()
                            vim.lsp.buf_detach_client(bufnr, event.data.client_id)
                        end)
                        return
                    end

                    local client = vim.lsp.get_client_by_id(event.data.client_id)
                    if client and client.name == "ruff" then
                        -- Leave hover docs to ty so Python buffers do not show duplicate popups.
                        client.server_capabilities.hoverProvider = false
                    end

                    map_lsp_keybinds(bufnr)
                end,
            })

            for name, config in pairs(servers) do
                vim.lsp.config(name, vim.tbl_deep_extend("force", { capabilities = capabilities }, config))
                vim.lsp.enable(name)
            end
        end,
    },
}
