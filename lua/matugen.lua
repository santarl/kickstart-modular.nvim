local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#f2e7d9',
    base01 = '#e2caac',
    base02 = '#e2caac',
    base03 = '#96826a',
    base04 = '#5b5753',
    base05 = '#1b1a18',
    base06 = '#1b1a18',
    base07 = '#1b1a18',
    base08 = '#9e5535',
    base09 = '#654900',
    base0A = '#85630a',
    base0B = '#5b702a',
    base0C = '#007667',
    base0D = '#6262a2',
    base0E = '#965378',
    base0F = '#7c3b1c',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#1b1a18',   bg = '#f2e7d9' })
  hi('TelescopeBorder',         { fg = '#96826a', bg = '#f2e7d9' })
  hi('TelescopePromptNormal',   { fg = '#1b1a18',   bg = '#f2e7d9' })
  hi('TelescopePromptBorder',   { fg = '#96826a', bg = '#f2e7d9' })
  hi('TelescopePromptPrefix',   { fg = '#6262a2',  bg = '#f2e7d9' })
  hi('TelescopePromptCounter',  { fg = '#5b5753', bg = '#f2e7d9' })
  hi('TelescopePromptTitle',    { fg = '#f2e7d9',   bg = '#6262a2' })
  hi('TelescopePreviewTitle',   { fg = '#f2e7d9',   bg = '#5b702a' })
  hi('TelescopeResultsTitle',   { fg = '#f2e7d9',   bg = '#007667' })
  hi('TelescopeSelection',      { fg = '#1b1a18',   bg = '#e2caac' })
  hi('TelescopeSelectionCaret', { fg = '#6262a2',  bg = '#e2caac' })
  hi('TelescopeMatching',       { fg = '#6262a2',  bold = true })

  -- mini.pick
  hi('MiniPickNormal',          { fg = '#1b1a18',   bg = '#f2e7d9' })
  hi('MiniPickBorder',          { fg = '#96826a', bg = '#f2e7d9' })
  hi('MiniPickPrompt',          { fg = '#1b1a18',   bg = '#f2e7d9' })
  hi('MiniPickPromptPrefix',    { fg = '#6262a2',  bg = '#f2e7d9' })
  hi('MiniPickBorderText',      { fg = '#f2e7d9',   bg = '#6262a2' })
  hi('MiniPickMatchCurrent',    { fg = '#1b1a18',   bg = '#e2caac' })
  hi('MiniPickPromptCaret',     { fg = '#6262a2',  bg = '#e2caac' })
  hi('MiniPickMatchRanges',     { fg = '#6262a2',  bold = true })
end

-- Register a signal handler for SIGUSR1 (matugen updates).
if _G.__matugen_signal then
  _G.__matugen_signal:stop()
  _G.__matugen_signal:close()
end

local signal = vim.uv.new_signal()
_G.__matugen_signal = signal
signal:start(
  'sigusr1',
  vim.schedule_wrap(function()
    package.loaded['matugen'] = nil
    require('matugen').setup()
  end)
)

return M
