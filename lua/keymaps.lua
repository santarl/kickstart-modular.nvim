-- [[ Basic Keymaps ]]
--  See `:help vim.keymap.set()`

-- Clear highlights on search when pressing <Esc> in normal mode
--  See `:help hlsearch`
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')

-- Diagnostic keymaps
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })

-- Exit terminal mode in the builtin terminal with a shortcut that is a bit easier
-- for people to discover. Otherwise, you normally need to press <C-\><C-n>, which
-- is not what someone will guess without a bit more experience.
--
-- NOTE: This won't work in all terminal emulators/tmux/etc. Try your own mapping
-- or just use <C-\><C-n> to exit terminal mode
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- TIP: Disable arrow keys in normal mode
-- vim.keymap.set('n', '<left>', '<cmd>echo "Use h to move!!"<CR>')
-- vim.keymap.set('n', '<right>', '<cmd>echo "Use l to move!!"<CR>')
-- vim.keymap.set('n', '<up>', '<cmd>echo "Use k to move!!"<CR>')
-- vim.keymap.set('n', '<down>', '<cmd>echo "Use j to move!!"<CR>')

-- Keybinds to make split navigation easier.
--  Use CTRL+<hjkl> to switch between windows
--
--  See `:help wincmd` for a list of all window commands
vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

-- [[ Basic Autocommands ]]
--  See `:help lua-guide-autocommands`

-- Highlight when yanking (copying) text
--  Try it with `yap` in normal mode
--  See `:help vim.hl.hl_op()`
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function()
    vim.hl.hl_op()
  end,
})

-- vim: ts=2 sts=2 sw=2 et

-- Copy :messages history to system clipboard
vim.keymap.set('n', '<leader>sm', function()
  vim.fn.setreg('+', vim.fn.execute('messages'))
  vim.notify('Copied :messages to clipboard')
end, { desc = '[S]ave [M]essages to clipboard' })

-- Smart <Space> in terminal mode: if prompt has no command typed yet, exit to Normal mode and trigger <leader>
vim.keymap.set('t', '<Space>', function()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2]
  local before_cursor = line:sub(1, col)

  -- Match an empty shell prompt ending in common prompt symbols (+ optional trailing space)
  if before_cursor:match('[❯%$#%%➜›]%s*$') then
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<C-\\><C-n><Space>', true, false, true), 'm', false)
  else
    vim.api.nvim_feedkeys(' ', 'n', false)
  end
end, { desc = 'Smart <leader> on empty terminal prompt' })

-- Copy and paste with system clipboard in Visual mode
vim.keymap.set('v', '<C-c>', '"+y', { desc = 'Copy selection to system clipboard' })
vim.keymap.set('v', '<C-v>', '"+P', { desc = 'Paste from system clipboard' })
vim.keymap.set('n', '<C-v>', '"+p', { desc = 'Paste from system clipboard' })
