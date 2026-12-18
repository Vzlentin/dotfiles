-- Go to session N of the focused host, in sidebar order, like Herdr's
-- switch_workspace. N past the last session does nothing.

local show_session = require("rex_config.show_session")

rex.action({
    name = "goto_session",
    title = "Go to Session N",
    category = "Sessions",
    keywords = "session workspace number index jump",
    args = { index = "integer" },
    run = function(ctx, args)
        local listed = rex.call("session.list", {})
        local sess = listed and listed.sessions and listed.sessions[args.index]
        if sess and sess.session_id ~= ctx.session_id then
            show_session.select(ctx, ctx.server, sess.session_id)
        end
    end,
})
