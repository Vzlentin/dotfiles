-- Jump to the agent pane with the newest unread alert (blocked, error or done)
-- on every connected host, skipping the current pane. A jump marks the alert read.
-- Opens the activity view when no alert is unread.

local agents = require("rex_config.agents")

local function state_path()
    local dir = os.getenv("TMPDIR")
    if dir and dir ~= "" then
        return dir:gsub("/+$", "") .. "/rex-seen-pings.json"
    end
    local user = (os.getenv("USER") or "user"):gsub("[^%w_-]", "_")
    return "/tmp/rex-seen-pings-" .. user .. ".json"
end

local function load_seen()
    local f = io.open(state_path(), "r")
    if not f then
        return {}
    end
    local raw = f:read("*a")
    f:close()
    local ok, data = pcall(rex.json.decode, raw)
    if ok and type(data) == "table" then
        return data
    end
    return {}
end

local function save_seen(seen)
    -- Keep the map bounded without dropping other hosts' recent entries.
    local keys = {}
    for k in pairs(seen) do
        keys[#keys + 1] = k
    end
    if #keys > 100 then
        table.sort(keys, function(a, b)
            return (seen[a] or "") > (seen[b] or "")
        end)
        local trimmed = {}
        for i = 1, 100 do
            trimmed[keys[i]] = seen[keys[i]]
        end
        seen = trimmed
    end
    local ok, encoded = pcall(rex.json.encode, seen)
    if not ok then
        return
    end
    local f = io.open(state_path(), "w")
    if not f then
        return
    end
    f:write(encoded)
    f:close()
end

local alert_states = { blocked = true, error = true, done = true }

-- The latest update among a pane's alert records, or "" when it has none.
local function latest_alert(records)
    local ts = ""
    for _, rec in ipairs(records) do
        local t = rec.updated_at or ""
        if alert_states[rec.state] and t > ts then
            ts = t
        end
    end
    return ts
end

rex.action({
    name = "focus_last_ping",
    title = "Focus Last Unread Agent Ping",
    category = "Agents",
    keywords = "agent ping unread activity done blocked",
    run = function(ctx)
        local seen = load_seen()
        local dirty = false
        local best, best_ts
        for _, agent in ipairs(agents.list(ctx)) do
            local ts = latest_alert(agent.records)
            if ts > (seen[agent.block_id] or "") then
                if agent.block_id == ctx.block_id then
                    -- The pane we are looking at: its alert is read.
                    seen[agent.block_id] = ts
                    dirty = true
                elseif best == nil or ts > best_ts then
                    best, best_ts = agent, ts
                end
            end
        end

        if best then
            seen[best.block_id] = best_ts
            dirty = true
        end
        if dirty then
            save_seen(seen)
        end
        if best then
            agents.focus(ctx, best)
        else
            rex.client.queue("client.sidebar.activity.toggle", {})
        end
    end,
})
