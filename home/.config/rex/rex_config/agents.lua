-- Agent panes: terminal blocks that report program status (OSC 7501), like
-- the panes the Rex activity view shows. Calls go to the server of the
-- focused session, so the list covers one host.

local terminal = "com.superlogical.terminal"

local M = {}

-- Agent panes in sidebar order: sessions, then tabs, then layers, then layout.
-- Each entry: session_id, window_id, block_id, records.
function M.list()
    local agents = {}
    local listed = rex.call("session.list", {})
    for _, sess in ipairs((listed and listed.sessions) or {}) do
        local view = rex.call("session.view", { session_id = sess.session_id })
        for _, win in ipairs((view and view.windows) or {}) do
            for _, layer in ipairs(win.layers or {}) do
                for _, block in ipairs(layer.blocks or {}) do
                    if block.creator_name == terminal then
                        local status = rex.call("block.method", {
                            session_id = sess.session_id,
                            block_id = block.block_id,
                            method = "program_status",
                            args = {},
                        })
                        local records = (status and status.records) or {}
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
