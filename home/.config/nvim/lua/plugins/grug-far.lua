return {
    {
        "MagicDuck/grug-far.nvim",
        cmd = { "GrugFar", "GrugFarWithin" },
        keys = {
            {
                "<leader>sr",
                function()
                    require("grug-far").open({ transient = true })
                end,
                desc = "Search and replace",
            },
            {
                "<leader>sr",
                function()
                    require("grug-far").with_visual_selection({ transient = true })
                end,
                mode = "x",
                desc = "Search and replace selection",
            },
        },
        opts = {
            windowCreationCommand = "botright 18split",
            openTargetWindow = { preferredLocation = "above" },
            headerMaxWidth = 80,
            helpLine = { enabled = false },
            showCompactInputs = true,
            showInputsTopPadding = false,
            showInputsBottomPadding = false,
            showEngineInfo = false,
            showStatusIcon = false,
            folding = { enabled = false },
            resultLocation = { showNumberLabel = false },
            engines = {
                ripgrep = {
                    placeholders = { enabled = false },
                },
            },
        },
    },
}
