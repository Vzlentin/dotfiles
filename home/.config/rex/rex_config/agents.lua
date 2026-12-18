-- Agent panes: terminal blocks that report program status (OSC 7501), like
-- the panes the Rex activity view shows. The list covers the host of the
-- focused session, then every other host the client is connected to.

local show_session = require("rex_config.show_session")

local terminal = "com.superlogical.terminal"

local M = {}

-- The host labels to scan, the focused session's host first. nil is the
-- host that plain rex calls reach: ctx.server, else the bundled server.
local function hosts(ctx)
    local labels = { ctx.server or false }
    local ok, others = pcall(rex.servers)
    for _, label in ipairs((ok and others) or {}) do
        if label ~= ctx.server then
            labels[#labels + 1] = label
        end
    end
    return labels
end

local function host_api(label)
    if label then
        return rex.server(label)
    end
    return rex
end

local function list_host(agents, label)
    local api = host_api(label)
    local ok_list, listed = pcall(api.call, "session.list", {})
    if not ok_list or type(listed) ~= "table" then
        return
    end
    for _, sess in ipairs(listed.sessions or {}) do
        -- Calls on a session fail with a conflict until the caller attaches to it.
        pcall(api.session.attach, { session_id = sess.session_id })
        local ok_view, view = pcall(api.call, "session.view", { session_id = sess.session_id })
        for _, win in ipairs((ok_view and type(view) == "table" and view.windows) or {}) do
            for _, layer in ipairs(win.layers or {}) do
                for _, block in ipairs(layer.blocks or {}) do
                    if block.creator_name == terminal then
                        local ok_status, status = pcall(api.call, "block.method", {
                            session_id = sess.session_id,
                            block_id = block.block_id,
                            method = "program_status",
                            args = {},
                        })
                        local records = (ok_status and type(status) == "table" and status.records) or {}
                        if #records > 0 then
                            agents[#agents + 1] = {
                                server = label,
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
end

-- Agent panes in sidebar order: hosts, then sessions, then tabs, then layers,
-- then layout. Each entry: server (a host label, or nil for the bundled
-- server), session_id, window_id, block_id, records.
function M.list(ctx)
    local agents = {}
    for _, label in ipairs(hosts(ctx)) do
        list_host(agents, label or nil)
    end
    return agents
end

-- Focus an agent pane, and show its session when it is another one.
function M.focus(ctx, agent)
    host_api(agent.server).call("session.focus_block", {
        session_id = agent.session_id,
        block_id = agent.block_id,
    })
    if agent.session_id ~= ctx.session_id then
        show_session.select(ctx, agent.server, agent.session_id, agent.window_id)
    end
end

return M
