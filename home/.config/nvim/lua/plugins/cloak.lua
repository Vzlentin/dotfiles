return {
    {
        "laytan/cloak.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            patterns = {
                { file_pattern = ".env*", cloak_pattern = "=.+" },
                { file_pattern = "*.vars*", cloak_pattern = "=.+" },
                { file_pattern = "config.toml", cloak_pattern = "(token%s*=%s*).+", replace = "%1" },
            },
        },
    },
}
