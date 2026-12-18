-- Show a session in the client that ran the action.
-- rex.client.queue goes through the server that runs the action. Rex for
-- Mac runs actions on its bundled server, which does not know the sessions
-- of a remote host, so session.select fails there with "not found on this
-- server". For a session on a remote host, ask the client through that
-- host's server instead.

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
local function remote_client_id(server, ctx, session_id)
    local listed = server.call("client.list", { kinds = { "app" } })
    local fallback
    for _, client in ipairs((listed and listed.clients) or {}) do
        if client.connection_state ~= "lost" then
            if client.client_id == ctx.client_id then
                return client.client_id
            end
            if not fallback and attached(client, session_id) then
                fallback = client.client_id
            end
        end
    end
    return fallback
end

-- server_label is the label of the session's host, as in ctx.server, or nil for
-- the bundled server.
function M.select(ctx, server_label, session_id, window_id)
    local args = { session_id = session_id, window_id = window_id }
    if not server_label then
        rex.client.queue("session.select", args)
        return
    end
    local server = rex.server(server_label)
    local client_id = remote_client_id(server, ctx, session_id)
    if not client_id then
        error("no app client is attached on " .. server_label, 0)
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
