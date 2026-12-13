-- Jump to the most recently alerted agent pane of the focused host.
-- Prefers blocked, error, and done states over working, skipping the current pane.
-- Falls back to the built-in activity view when no agent pane qualifies.

local agents = require("rex_config.agents")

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
    title = "Focus Last Agent Ping",
    category = "Agents",
    keywords = "agent ping unread activity done blocked",
    run = function(ctx)
        local best, best_prio, best_ts
        for _, agent in ipairs(agents.list()) do
            if agent.block_id ~= ctx.block_id then
                local prio, ts = rank(agent.records)
                if prio > 0 and (best == nil or prio > best_prio or (prio == best_prio and ts > best_ts)) then
                    best, best_prio, best_ts = agent, prio, ts
                end
            end
        end

        if not best then
            rex.client.queue("client.sidebar.activity.toggle", {})
            return
        end
        agents.focus(ctx, best)
    end,
})
