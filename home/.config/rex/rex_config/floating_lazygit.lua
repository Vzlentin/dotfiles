-- Open lazygit in a centered floating overlay using the active pane's working directory.

local terminal = "com.superlogical.terminal"

local function active_cwd(ctx)
    local ok, res = pcall(rex.block.call, terminal, "pwd", { block_id = ctx.block_id })
    if ok and type(res) == "table" and type(res.pwd) == "string" and res.pwd ~= "" then
        return res.pwd
    end
    return nil
end

rex.action({
    name = "floating_lazygit",
    title = "Floating Lazygit",
    category = "Panes",
    keywords = "git lazygit float popup",
    run = function(ctx)
        local view = rex.session.view({})
        if not view or not view.active_window_id then
            return
        end

        local opts = { command = { "lazygit" } }
        local cwd = active_cwd(ctx)
        if cwd then
            opts.cwd = cwd
        end

        rex.session.new_layer({
            window_id = view.active_window_id,
            focus = true,
            bounds = { 0.05, 0.05, 0.90, 0.90 },
            layout = rex.layout.block({
                flavor = terminal .. ".shell",
                label = "lazygit",
                options = opts,
            }),
        })
    end,
})
