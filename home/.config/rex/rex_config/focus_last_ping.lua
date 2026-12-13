-- Jump to the most recently alerted unread agent pane of the focused host.
-- Prefers unseen blocked, error, and done states over seen ones and working,
-- skipping the current pane. Falls back to the activity view when none qualify.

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

local function state_priority(state)
    if state == "blocked" or state == "error" or state == "done" then
        return 2
    end
    if state == "working" then
        return 1
    end
    return 0
end

-- The best priority of a pane's records, and the latest update at that priority.
local function rank(records)
    local prio, ts = 0, ""
    for _, rec in ipairs(records) do
        local p = state_priority(rec.state)
        local t = rec.updated_at or ""
        if p > prio or (p == prio and t > ts) then
            prio, ts = p, t
        end
    end
    return prio, ts
end

rex.action({
    name = "focus_last_ping",
    title = "Focus Last Unread Agent Ping",
    category = "Agents",
    keywords = "agent ping unread activity done blocked",
    run = function(ctx)
        local seen = load_seen()
        local list = agents.list()
        local dirty = false

        -- Treat the pane we are already looking at as read for its current alert.
        for _, agent in ipairs(list) do
            if agent.block_id == ctx.block_id then
                local prio, ts = rank(agent.records)
                if prio >= 2 and ts > (seen[agent.block_id] or "") then
                    seen[agent.block_id] = ts
                    dirty = true
                end
            end
        end

        local best, best_prio, best_ts
        for _, agent in ipairs(list) do
            if agent.block_id ~= ctx.block_id then
                local prio, ts = rank(agent.records)
                if prio == 2 and ts > (seen[agent.block_id] or "") then
                    prio = 3
                end
                if prio > 0 and (best == nil or prio > best_prio or (prio == best_prio and ts > best_ts)) then
                    best, best_prio, best_ts = agent, prio, ts
                end
            end
        end

        if not best then
            if dirty then
                save_seen(seen)
            end
            rex.client.queue("client.sidebar.activity.toggle", {})
            return
        end

        if best_prio >= 2 and best_ts > (seen[best.block_id] or "") then
            seen[best.block_id] = best_ts
            dirty = true
        end
        if dirty then
            save_seen(seen)
        end
        agents.focus(ctx, best)
    end,
})
