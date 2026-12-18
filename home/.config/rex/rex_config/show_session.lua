-- Show a session in the client that ran the action.
-- rex.client.queue goes through the server that runs the action. For a
-- session on a remote host, Rex for Mac runs the action on its bundled
-- server, which does not know that session, so session.select fails with
-- "not found on this server". Ask the client through the session's own
-- server (ctx.server) instead.

local M = {}

local function attached(client, session_id)
    for _, id in ipairs(client.session_ids or {}) do
        if id == session_id then
            return true
        end
    end
    return false
end

-- The client's ID on the remote server: the client that ran the action if
-- that server knows it, else the first app attached to the session.
local function remote_client_id(server, ctx)
    local listed = server.call("client.list", { kinds = { "app" } })
    local fallback
    for _, client in ipairs((listed and listed.clients) or {}) do
        if client.connection_state ~= "lost" then
            if client.client_id == ctx.client_id then
                return client.client_id
            end
            if not fallback and attached(client, ctx.session_id) then
                fallback = client.client_id
            end
        end
    end
    return fallback
end

function M.select(ctx, session_id, window_id)
    local args = { session_id = session_id, window_id = window_id }
    if not ctx.server then
        rex.client.queue("session.select", args)
        return
    end
    local server = rex.server(ctx.server)
    local client_id = remote_client_id(server, ctx)
    if not client_id then
        error("no app client is attached on " .. ctx.server, 0)
    end
    local _, err = server.call("client.perform", {
        client_id = client_id,
        action = "session.select",
        args = args,
        timeout_ms = 5000,
    })
    if err then
        error(err, 0)
    end
end

return M
