-- Uses terminal palette indexes 0-15 so the terminal theme sets every accent color,
-- plus one subtle grayscale surface index (238 dark / 254 light) for the statusline.
vim.cmd("highlight clear")
vim.g.colors_name = "terminal"

local bar_bg = vim.o.background == "light" and 254 or 238

local groups = {
    Comment = { ctermfg = 8, italic = true },
    Constant = { ctermfg = 5 },
    String = { ctermfg = 2 },
    Identifier = {},
    Function = { ctermfg = 4 },
    Statement = { ctermfg = 1 },
    PreProc = { ctermfg = 1 },
    Type = { ctermfg = 3 },
    Special = { ctermfg = 6 },

    LineNr = { ctermfg = 8 },
    NonText = { ctermfg = 8 },
    Conceal = { ctermfg = 8 },
    Folded = { ctermfg = 8 },
    WinSeparator = { ctermfg = 8 },
    Visual = { reverse = true },
    Search = { ctermfg = 3, reverse = true },
    IncSearch = { ctermfg = 3, reverse = true, bold = true },
    CurSearch = { link = "IncSearch" },
    StatusLine = { ctermbg = bar_bg },
    StatusLineNC = { ctermfg = 8, ctermbg = bar_bg },
    StatusLineDim = { ctermfg = 8, ctermbg = bar_bg },
    StatusLineFile = { bold = true, ctermbg = bar_bg },
    StatusLineGit = { ctermfg = 5, ctermbg = bar_bg },
    StatusLineModified = { ctermfg = 3, bold = true, ctermbg = bar_bg },
    StatusLineReadonly = { ctermfg = 1, bold = true, ctermbg = bar_bg },
    StatusLineAdd = { ctermfg = 2, ctermbg = bar_bg },
    StatusLineChange = { ctermfg = 3, ctermbg = bar_bg },
    StatusLineDelete = { ctermfg = 1, ctermbg = bar_bg },
    StatusLineDiagError = { ctermfg = 1, ctermbg = bar_bg },
    StatusLineDiagWarn = { ctermfg = 3, ctermbg = bar_bg },
    StatusLineDiagInfo = { ctermfg = 4, ctermbg = bar_bg },
    StatusLineDiagHint = { ctermfg = 6, ctermbg = bar_bg },
    StatusLineModeNormal = { ctermfg = 4, bold = true, reverse = true },
    StatusLineModeInsert = { ctermfg = 2, bold = true, reverse = true },
    StatusLineModeVisual = { ctermfg = 5, bold = true, reverse = true },
    StatusLineModeReplace = { ctermfg = 1, bold = true, reverse = true },
    StatusLineModeCommand = { ctermfg = 3, bold = true, reverse = true },
    StatusLineModeTerminal = { ctermfg = 6, bold = true, reverse = true },
    TabLineFill = { ctermbg = bar_bg },
    TabLine = { ctermfg = 8, ctermbg = bar_bg },
    TabLineSel = { ctermfg = 4, bold = true, reverse = true },
    TabLineModified = { ctermfg = 3, ctermbg = bar_bg },
    TabLineSelModified = { ctermfg = 4, bold = true, reverse = true },
    TabLineSeparator = { ctermfg = 8, ctermbg = bar_bg },
    Pmenu = {},
    PmenuSel = { reverse = true },
    PmenuThumb = { ctermbg = 8 },
    PmenuBorder = { ctermfg = 8 },
    NormalFloat = {},
    FloatBorder = { ctermfg = 8 },
    FloatTitle = { bold = true },
    MatchParen = { bold = true, underline = true },

    DiagnosticError = { ctermfg = 1 },
    DiagnosticWarn = { ctermfg = 3 },
    DiagnosticInfo = { ctermfg = 4 },
    DiagnosticHint = { ctermfg = 6 },
    DiagnosticOk = { ctermfg = 2 },
    DiagnosticUnderlineError = { ctermfg = 1, underline = true },
    DiagnosticUnderlineWarn = { ctermfg = 3, underline = true },
    DiagnosticUnderlineInfo = { ctermfg = 4, underline = true },
    DiagnosticUnderlineHint = { ctermfg = 6, underline = true },

    LspInlayHint = { ctermfg = 8, italic = true },
    LspReferenceText = { underline = true },
    LspReferenceRead = { underline = true },
    LspReferenceWrite = { bold = true, underline = true },

    BlinkCmpMenu = { link = "Pmenu" },
    BlinkCmpMenuBorder = { link = "FloatBorder" },
    BlinkCmpMenuSelection = { link = "PmenuSel" },
    BlinkCmpDoc = { link = "NormalFloat" },
    BlinkCmpDocBorder = { link = "FloatBorder" },
    BlinkCmpSignatureHelp = { link = "NormalFloat" },
    BlinkCmpSignatureHelpBorder = { link = "FloatBorder" },
    BlinkCmpLabelMatch = { ctermfg = 3, bold = true },
    BlinkCmpKind = { ctermfg = 6 },
    BlinkCmpGhostText = { ctermfg = 8 },

    SnacksIndent = { ctermfg = 8 },
    SnacksIndentScope = { ctermfg = 4 },
    SnacksPickerMatch = { ctermfg = 3, bold = true },
    SnacksPickerBorder = { link = "FloatBorder" },

    GitSignsAdd = { ctermfg = 2 },
    GitSignsChange = { ctermfg = 3 },
    GitSignsDelete = { ctermfg = 1 },

    GrugFarInputLabel = { ctermfg = 4, bold = true },
    GrugFarResultsPath = { ctermfg = 4, underline = true },
    GrugFarResultsChangeIndicator = { link = "GitSignsChange" },
    GrugFarResultsRemoveIndicator = { link = "GitSignsDelete" },
    GrugFarResultsAddIndicator = { link = "GitSignsAdd" },

    DiffAdd = { ctermfg = 2, reverse = true },
    DiffChange = { ctermfg = 3, underline = true },
    DiffDelete = { ctermfg = 1, bold = true },
    DiffText = { ctermfg = 3, reverse = true, bold = true },
    Added = { ctermfg = 2 },
    Changed = { ctermfg = 3 },
    Removed = { ctermfg = 1 },

    -- render-markdown.nvim: colored headings and gray code borders, no backgrounds.
    -- The plugin replaces empty groups with its defaults, so these link to Normal.
    RenderMarkdownH1 = { ctermfg = 4, bold = true },
    RenderMarkdownH2 = { ctermfg = 5, bold = true },
    RenderMarkdownH3 = { ctermfg = 6, bold = true },
    RenderMarkdownH4 = { ctermfg = 2, bold = true },
    RenderMarkdownH5 = { ctermfg = 3, bold = true },
    RenderMarkdownH6 = { ctermfg = 1, bold = true },
    RenderMarkdownH1Bg = { link = "Normal" },
    RenderMarkdownH2Bg = { link = "Normal" },
    RenderMarkdownH3Bg = { link = "Normal" },
    RenderMarkdownH4Bg = { link = "Normal" },
    RenderMarkdownH5Bg = { link = "Normal" },
    RenderMarkdownH6Bg = { link = "Normal" },
    RenderMarkdownCode = { link = "Normal" },
    RenderMarkdownCodeInline = { link = "Normal" },
    RenderMarkdownCodeBorder = { ctermbg = 8 },
    RenderMarkdownCodeInfo = { ctermfg = 15 },
}

for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
end

for level = 1, 6 do
    vim.api.nvim_set_hl(0, "@markup.heading." .. level .. ".markdown", { link = "RenderMarkdownH" .. level })
end
