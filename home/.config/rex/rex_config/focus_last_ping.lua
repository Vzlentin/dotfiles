-- Jump to the most recently alerted agent pane across all sessions.
-- Prefers blocked, error, and done states over working, skipping the current pane.
-- Falls back to the built-in activity picker when no program status records exist.

local terminal = "com.superlogical.terminal"

local function state_priority(state)
    if state == "blocked" or state == "error" or state == "done" then
        return 2
    end
    if state == "working" then
        return 1
    end
    return 0
end

local function best_record_for_block(session_id, block_id)
    local ok, res = pcall(rex.call, "block.method", {
        session_id = session_id,
        block_id = block_id,
        method = terminal .. ".program_status",
        args = {},
    })
    if not ok or type(res) ~= "table" or type(res.records) ~= "table" then
        return nil
    end

    local best_prio = 0
    local best_ts = ""
    for _, rec in ipairs(res.records) do
        local prio = state_priority(rec.state)
        local ts = rec.updated_at or ""
        if prio > best_prio or (prio == best_prio and prio > 0 and ts > best_ts) then
            best_prio = prio
            best_ts = ts
        end
    end

    if best_prio == 0 then
        return nil
    end
    return { priority = best_prio, updated_at = best_ts }
end

rex.action({
    name = "focus_last_ping",
    title = "Focus Last Agent Ping",
    category = "Agents",
    keywords = "agent ping unread activity done blocked",
    run = function(ctx)
        local listed, err = rex.call("session.list", {})
        if err ~= nil or type(listed) ~= "table" then
            rex.client.queue("client.sidebar.activity.toggle", {})
            return
        end

        local best
        for _, sess in ipairs(listed.sessions or {}) do
            local view = rex.call("session.view", { session_id = sess.session_id })
            for _, win in ipairs((view and view.windows) or {}) do
                for _, layer in ipairs(win.layers or {}) do
                    for _, block in ipairs(layer.blocks or {}) do
                        if block.creator_name == terminal and block.block_id ~= ctx.block_id then
                            local candidate = best_record_for_block(sess.session_id, block.block_id)
                            if candidate then
                                local better = best == nil
                                    or candidate.priority > best.priority
                                    or (candidate.priority == best.priority and candidate.updated_at > best.updated_at)
                                if better then
                                    best = {
                                        session_id = sess.session_id,
                                        window_id = win.window_id,
                                        block_id = block.block_id,
                                        priority = candidate.priority,
                                        updated_at = candidate.updated_at,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end

        if not best then
            rex.client.queue("client.sidebar.activity.toggle", {})
            return
        end

        rex.call("session.focus_block", {
            session_id = best.session_id,
            block_id = best.block_id,
        })
        if best.session_id ~= ctx.session_id then
            rex.client.queue("session.select", {
                session_id = best.session_id,
                window_id = best.window_id,
            })
        end
    end,
})
