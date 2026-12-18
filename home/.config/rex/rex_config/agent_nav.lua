-- Previous and next agent pane across connected hosts, in sidebar order, with
-- wrap-around, like Herdr's previous_agent and next_agent.
-- From a pane that is not an agent, next goes to the first agent and
-- previous to the last.

local agents = require("rex_config.agents")

local function step(ctx, delta)
    local list = agents.list(ctx)
    if #list == 0 then
        return
    end
    local current
    for i, agent in ipairs(list) do
        if agent.block_id == ctx.block_id then
            current = i
        end
    end
    local target
    if current then
        target = (current - 1 + delta) % #list + 1
    elseif delta > 0 then
        target = 1
    else
        target = #list
    end
    agents.focus(ctx, list[target])
end

rex.action({
    name = "agent_next",
    title = "Focus Next Agent",
    category = "Agents",
    keywords = "agent next cycle sweep",
    run = function(ctx)
        step(ctx, 1)
    end,
})

rex.action({
    name = "agent_previous",
    title = "Focus Previous Agent",
    category = "Agents",
    keywords = "agent previous cycle sweep",
    run = function(ctx)
        step(ctx, -1)
    end,
})
