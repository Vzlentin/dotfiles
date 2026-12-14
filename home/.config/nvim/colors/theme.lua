-- Colors come from the dotfiles theme (the Ghostty theme files), through lua/theme_colors.lua.
-- theme-sync writes that file: the theme palette, plus the Pi `system` surface colors that Herdr also uses.
-- In the specs below, a number is an ANSI palette index and a string is a key of theme_colors.lua.
vim.cmd("highlight clear")
vim.g.colors_name = "theme"

package.loaded.theme_colors = nil
local c = require("theme_colors")[vim.o.background == "light" and "light" or "dark"]

local bar = "toolPendingBg"

local groups = {
    Normal = { fg = "foreground", bg = "background" },
    Comment = { fg = 8, italic = true },
    Constant = { fg = 5 },
    String = { fg = 2 },
    Identifier = {},
    Function = { fg = 4 },
    Statement = { fg = 1 },
    PreProc = { fg = 1 },
    Type = { fg = 3 },
    Special = { fg = 6 },

    LineNr = { fg = "dim" },
    CursorLineNr = { fg = "muted", bold = true },
    NonText = { fg = "dim" },
    Conceal = { fg = "dim" },
    Folded = { fg = "muted", bg = bar },
    WinSeparator = { fg = "borderMuted" },
    Visual = { bg = "selectedBg" },
    Search = { bg = "searchMatchBg" },
    IncSearch = { fg = 3, reverse = true, bold = true },
    CurSearch = { link = "IncSearch" },
    StatusLine = { fg = "foreground", bg = bar },
    StatusLineNC = { fg = "dim", bg = bar },
    StatusLineDim = { fg = "dim", bg = bar },
    StatusLineFile = { fg = "foreground", bold = true, bg = bar },
    StatusLineGit = { fg = 5, bg = bar },
    StatusLineModified = { fg = 3, bold = true, bg = bar },
    StatusLineReadonly = { fg = 1, bold = true, bg = bar },
    StatusLineAdd = { fg = 2, bg = bar },
    StatusLineChange = { fg = 3, bg = bar },
    StatusLineDelete = { fg = 1, bg = bar },
    StatusLineDiagError = { fg = 1, bg = bar },
    StatusLineDiagWarn = { fg = 3, bg = bar },
    StatusLineDiagInfo = { fg = 4, bg = bar },
    StatusLineDiagHint = { fg = 6, bg = bar },
    StatusLineModeNormal = { fg = 4, bold = true, reverse = true },
    StatusLineModeInsert = { fg = 2, bold = true, reverse = true },
    StatusLineModeVisual = { fg = 5, bold = true, reverse = true },
    StatusLineModeReplace = { fg = 1, bold = true, reverse = true },
    StatusLineModeCommand = { fg = 3, bold = true, reverse = true },
    StatusLineModeTerminal = { fg = 6, bold = true, reverse = true },
    TabLineFill = { bg = bar },
    TabLine = { fg = "dim", bg = bar },
    TabLineSel = { fg = 4, bold = true, reverse = true },
    TabLineModified = { fg = 3, bg = bar },
    TabLineSelModified = { fg = 4, bold = true, reverse = true },
    TabLineSeparator = { fg = "dim", bg = bar },
    Pmenu = { bg = bar },
    PmenuSel = { bg = "selectedBg" },
    PmenuSbar = { bg = "scrollbarTrack" },
    PmenuThumb = { bg = "scrollbarThumb" },
    PmenuBorder = { fg = "borderMuted", bg = bar },
    NormalFloat = { bg = "background" },
    FloatBorder = { fg = "borderMuted" },
    FloatTitle = { fg = "foreground", bold = true },
    MatchParen = { bold = true, underline = true },

    DiagnosticError = { fg = 1 },
    DiagnosticWarn = { fg = 3 },
    DiagnosticInfo = { fg = 4 },
    DiagnosticHint = { fg = 6 },
    DiagnosticOk = { fg = 2 },
    DiagnosticUnderlineError = { sp = 1, underline = true },
    DiagnosticUnderlineWarn = { sp = 3, underline = true },
    DiagnosticUnderlineInfo = { sp = 4, underline = true },
    DiagnosticUnderlineHint = { sp = 6, underline = true },

    LspInlayHint = { fg = "dim", italic = true },
    LspReferenceText = { underline = true },
    LspReferenceRead = { underline = true },
    LspReferenceWrite = { bold = true, underline = true },

    BlinkCmpMenu = { link = "Pmenu" },
    BlinkCmpMenuBorder = { link = "PmenuBorder" },
    BlinkCmpMenuSelection = { link = "PmenuSel" },
    BlinkCmpDoc = { link = "NormalFloat" },
    BlinkCmpDocBorder = { link = "FloatBorder" },
    BlinkCmpSignatureHelp = { link = "NormalFloat" },
    BlinkCmpSignatureHelpBorder = { link = "FloatBorder" },
    BlinkCmpLabelMatch = { fg = 3, bold = true },
    BlinkCmpKind = { fg = 6 },
    BlinkCmpGhostText = { fg = "dim" },

    SnacksIndent = { fg = "scrollbarTrack" },
    SnacksIndentScope = { fg = 4 },
    SnacksPickerMatch = { fg = 3, bold = true },
    SnacksPickerBorder = { link = "FloatBorder" },

    GitSignsAdd = { fg = 2 },
    GitSignsChange = { fg = 3 },
    GitSignsDelete = { fg = 1 },

    GrugFarInputLabel = { fg = 4, bold = true },
    GrugFarResultsPath = { fg = 4, underline = true },
    GrugFarResultsChangeIndicator = { link = "GitSignsChange" },
    GrugFarResultsRemoveIndicator = { link = "GitSignsDelete" },
    GrugFarResultsAddIndicator = { link = "GitSignsAdd" },

    DiffAdd = { bg = "toolSuccessBg" },
    DiffChange = { bg = bar },
    DiffDelete = { fg = 1, bg = "toolErrorBg" },
    DiffText = { bg = "searchMatchBg", bold = true },
    Added = { fg = 2 },
    Changed = { fg = 3 },
    Removed = { fg = 1 },

    -- render-markdown.nvim: colored headings and gray code borders, no backgrounds.
    -- The plugin replaces empty groups with its defaults, so these link to Normal.
    RenderMarkdownH1 = { fg = 4, bold = true },
    RenderMarkdownH2 = { fg = 5, bold = true },
    RenderMarkdownH3 = { fg = 6, bold = true },
    RenderMarkdownH4 = { fg = 2, bold = true },
    RenderMarkdownH5 = { fg = 3, bold = true },
    RenderMarkdownH6 = { fg = 1, bold = true },
    RenderMarkdownH1Bg = { link = "Normal" },
    RenderMarkdownH2Bg = { link = "Normal" },
    RenderMarkdownH3Bg = { link = "Normal" },
    RenderMarkdownH4Bg = { link = "Normal" },
    RenderMarkdownH5Bg = { link = "Normal" },
    RenderMarkdownH6Bg = { link = "Normal" },
    RenderMarkdownCode = { link = "Normal" },
    RenderMarkdownCodeInline = { link = "Normal" },
    RenderMarkdownCodeBorder = { bg = bar },
    RenderMarkdownCodeInfo = { fg = "muted" },
}

local function color(value)
    if type(value) == "number" then
        return c.palette[value]
    end
    return c[value] or error("theme_colors.lua has no color " .. value)
end

for name, spec in pairs(groups) do
    for _, key in ipairs({ "fg", "bg", "sp" }) do
        if spec[key] then
            spec[key] = color(spec[key])
        end
    end
    vim.api.nvim_set_hl(0, name, spec)
end

for index = 0, 15 do
    vim.g["terminal_color_" .. index] = c.palette[index]
end

for level = 1, 6 do
    vim.api.nvim_set_hl(0, "@markup.heading." .. level .. ".markdown", { link = "RenderMarkdownH" .. level })
end
