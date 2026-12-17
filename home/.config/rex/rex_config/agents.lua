-- Agent panes: terminal blocks that report program status (OSC 7501), like
-- the panes the Rex activity view shows. Calls go to the server of the
-- focused session, so the list covers one host.

local terminal = "com.superlogical.terminal"

local M = {}

-- Agent panes in sidebar order: sessions, then tabs, then layers, then layout.
-- Each entry: session_id, window_id, block_id, records.
function M.list()
    local agents = {}
    local ok_list, listed = pcall(rex.call, "session.list", {})
    if not ok_list or type(listed) ~= "table" then
        return agents
    end
    for _, sess in ipairs(listed.sessions or {}) do
        -- Calls on a session fail with a conflict until the caller attaches to it.
        pcall(rex.session.attach, { session_id = sess.session_id })
        local ok_view, view = pcall(rex.call, "session.view", { session_id = sess.session_id })
        for _, win in ipairs((ok_view and type(view) == "table" and view.windows) or {}) do
            for _, layer in ipairs(win.layers or {}) do
                for _, block in ipairs(layer.blocks or {}) do
                    if block.creator_name == terminal then
                        local ok_status, status = pcall(rex.call, "block.method", {
                            session_id = sess.session_id,
                            block_id = block.block_id,
                            method = "program_status",
                            args = {},
                        })
                        local records = (ok_status and type(status) == "table" and status.records) or {}
                        if #records > 0 then
                            agents[#agents + 1] = {
                                session_id = sess.session_id,
                                window_id = win.window_id,
                                block_id = block.block_id,
                                records = records,
                            }
                        end
                    end
                end
            end
        end
    end
    return agents
end

-- Focus an agent pane, and show its session when it is another one.
function M.focus(ctx, agent)
    rex.call("session.focus_block", {
        session_id = agent.session_id,
        block_id = agent.block_id,
    })
    if agent.session_id ~= ctx.session_id then
        rex.client.queue("session.select", {
            session_id = agent.session_id,
            window_id = agent.window_id,
        })
    end
end

return M
