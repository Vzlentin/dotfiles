-- smart-splits.nvim backend that moves focus to the next Herdr pane.
-- Pairs with home/.config/herdr/navigate.sh.
return {
    name = "smart-splits-backend-herdr",
    protocol_version = "3.0.0",
    detect = function()
        return vim.env.HERDR_ENV == "1" and vim.env.HERDR_PANE_ID ~= nil and vim.fn.executable("herdr") == 1
    end,
    move = function(direction)
        local result = vim.system(
            { "herdr", "pane", "focus", "--pane", vim.env.HERDR_PANE_ID, "--direction", direction },
            { text = true }
        ):wait(1000)
        local ok, reply = pcall(vim.json.decode, result.stdout)
        return ok and vim.tbl_get(reply, "result", "focus", "changed") == true
    end,
}
