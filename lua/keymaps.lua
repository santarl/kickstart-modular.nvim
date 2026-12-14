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

-- Terminal: copy sub-keymaps under <leader>ty (integrates natively with which-key)
local function term_yank_action(mode_key)
  if vim.bo.buftype ~= 'terminal' then
    vim.notify('Not in a terminal buffer', vim.log.levels.WARN)
    return
  end

  local buf = vim.api.nvim_get_current_buf()
  local line_count = vim.api.nvim_buf_line_count(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, line_count, false)

  local prompt_lines = {}
  for i = 1, #lines do
    if lines[i]:match('^%s*[❯%$#%%➜›]') then
      table.insert(prompt_lines, i)
    end
  end

  if #prompt_lines == 0 then
    vim.notify('Could not find any prompt in terminal', vim.log.levels.WARN)
    return
  end

  local function is_prompt_header(line)
    if not line or line:match('^%s*$') then
      return false
    end
    return line:match('^%s*[~/%.]') ~= nil or line:match('%d%d:%d%d:%d%d%s*[ap]m%s*$') ~= nil
  end

  local function find_cmd_end(cmd_start, limit_line)
    local cur = cmd_start
    while cur < limit_line do
      local line = lines[cur]
      local next_line = lines[cur + 1] or ''
      local has_backslash = line:match('\\%s*$') ~= nil
      local is_cont_prompt = next_line:match('^%s*[%a_]*>%s') ~= nil or next_line:match('^%s*…%s') ~= nil
      if has_backslash or is_cont_prompt then
        cur = cur + 1
      else
        break
      end
    end
    return cur
  end

  local current_prompt = prompt_lines[#prompt_lines]
  local current_top = current_prompt
  if current_prompt > 1 and is_prompt_header(lines[current_prompt - 1]) then
    current_top = current_prompt - 1
  end

  local last_cmd, last_prompt_top, last_cmd_end, output_start
  if #prompt_lines == 1 then
    -- Initial startup output (e.g. fastfetch) before the very first prompt
    last_prompt_top = 1
    last_cmd = 1
    last_cmd_end = 1
    output_start = 1
  else
    last_cmd = prompt_lines[#prompt_lines - 1]
    last_prompt_top = last_cmd
    if last_cmd > 1 and is_prompt_header(lines[last_cmd - 1]) then
      last_prompt_top = last_cmd - 1
    end
    last_cmd_end = find_cmd_end(last_cmd, current_top - 1)
    output_start = last_cmd_end + 1
  end
  local output_end = current_top - 1
  while output_end >= output_start and lines[output_end]:match('^%s*$') do
    output_end = output_end - 1
  end

  local anchor_end = math.max(last_cmd_end, output_end)

  local function visual_yank_lines(start_line, end_line, msg)
    vim.schedule(function()
      vim.api.nvim_win_set_cursor(0, { end_line, 0 })
      vim.cmd('normal! V')
      vim.api.nvim_win_set_cursor(0, { start_line, 0 })
      vim.defer_fn(function()
        if vim.fn.mode():match('[vV\22]') then
          vim.cmd('normal! "+y')
          if msg then
            vim.notify(msg)
          end
        end
      end, 180)
    end)
  end

  local function start_manual_stepper()
    local stops = {}
    for idx_p = 1, #prompt_lines - 1 do
      local p_line = prompt_lines[idx_p]
      local p_top = p_line
      if p_line > 1 and is_prompt_header(lines[p_line - 1]) then
        p_top = p_line - 1
      end

      if p_top ~= p_line then
        table.insert(stops, p_top)
      end
      table.insert(stops, p_line)

      local next_p = prompt_lines[idx_p + 1]
      local next_top = (next_p > 1 and is_prompt_header(lines[next_p - 1])) and (next_p - 1) or next_p
      local cmd_end = find_cmd_end(p_line, next_top - 1)

      local o_start = cmd_end + 1
      local o_end = next_top - 1
      while o_end >= o_start and lines[o_end]:match('^%s*$') do
        o_end = o_end - 1
      end
      if o_start <= o_end and o_start <= anchor_end then
        table.insert(stops, o_start)
      end
    end

    table.sort(stops)
    local uniq_stops = {}
    for _, s in ipairs(stops) do
      if s <= anchor_end and uniq_stops[#uniq_stops] ~= s then
        table.insert(uniq_stops, s)
      end
    end

    local initial_top = uniq_stops[#uniq_stops] or last_cmd

    vim.api.nvim_win_set_cursor(0, { anchor_end, 0 })
    vim.cmd('normal! V')
    vim.api.nvim_win_set_cursor(0, { initial_top, 0 })

    local temp_keys = { '<Up>', '<Down>', 'k', 'j', '<CR>', '<C-c>', 'y', '<Esc>', 'q' }
    local function cleanup()
      for _, lhs in ipairs(temp_keys) do
        pcall(vim.keymap.del, 'x', lhs, { buffer = buf })
      end
    end

    local function step_stop(dir)
      local cur = vim.api.nvim_win_get_cursor(0)[1]
      if dir < 0 then
        for i = #uniq_stops, 1, -1 do
          if uniq_stops[i] < cur then
            vim.api.nvim_win_set_cursor(0, { uniq_stops[i], 0 })
            return
          end
        end
      else
        for i = 1, #uniq_stops do
          if uniq_stops[i] > cur then
            vim.api.nvim_win_set_cursor(0, { uniq_stops[i], 0 })
            return
          end
        end
      end
    end

    local function copy_and_exit()
      local v_start = vim.fn.line('v')
      local v_end = vim.fn.line('.')
      if v_start == v_end and lines[v_start]:match('^%s*[❯%$#%%➜›]') then
        local _, col_end = lines[v_start]:find('^%s*[❯%$#%%➜›]%s*')
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'n', false)
        vim.schedule(function()
          vim.api.nvim_win_set_cursor(0, { v_start, col_end or 0 })
          vim.cmd('normal! v$h"+y')
          vim.notify('Copied command to clipboard')
        end)
      else
        vim.cmd('normal! "+y')
        vim.notify('Copied terminal selection to clipboard')
      end
      cleanup()
    end

    local function cancel()
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'n', false)
      cleanup()
    end

    local opts = { buffer = buf, silent = true }
    vim.keymap.set('x', '<Up>', function() step_stop(-1) end, opts)
    vim.keymap.set('x', 'k', function() step_stop(-1) end, opts)
    vim.keymap.set('x', '<Down>', function() step_stop(1) end, opts)
    vim.keymap.set('x', 'j', function() step_stop(1) end, opts)
    vim.keymap.set('x', '<CR>', copy_and_exit, opts)
    vim.keymap.set('x', '<C-c>', copy_and_exit, opts)
    vim.keymap.set('x', 'y', copy_and_exit, opts)
    vim.keymap.set('x', '<Esc>', cancel, opts)
    vim.keymap.set('x', 'q', cancel, opts)

    vim.api.nvim_create_autocmd('ModeChanged', {
      buffer = buf,
      once = true,
      callback = cleanup,
    })
  end

  if mode_key == 'y' then
    local count = anchor_end - last_prompt_top + 1
    visual_yank_lines(last_prompt_top, anchor_end, ('Copied %d lines (input + output block) to clipboard'):format(count))
  elseif mode_key == 'l' then
    local count = anchor_end - last_cmd_end + 1
    visual_yank_lines(last_cmd_end, anchor_end, ('Copied %d lines (last input line + output) to clipboard'):format(count))
  elseif mode_key == 'i' then
    local count = last_cmd_end - last_prompt_top + 1
    visual_yank_lines(last_prompt_top, last_cmd_end, ('Copied %d lines (input block) to clipboard'):format(count))
  elseif mode_key == 'c' then
    vim.schedule(function()
      local _, col_end = lines[last_cmd]:find('^%s*[❯%$#%%➜›]%s*')
      vim.api.nvim_win_set_cursor(0, { last_cmd, col_end or 0 })
      if last_cmd_end > last_cmd then
        vim.cmd('normal! v')
        vim.api.nvim_win_set_cursor(0, { last_cmd_end, #lines[last_cmd_end] })
      else
        vim.cmd('normal! v$h')
      end
      vim.defer_fn(function()
        if vim.fn.mode():match('[vV\22]') then
          vim.cmd('normal! "+y')
          vim.notify('Copied last command to clipboard')
        end
      end, 180)
    end)
  elseif mode_key == 'o' then
    if output_end < output_start then
      vim.notify('Last command produced no output', vim.log.levels.INFO)
      return
    end
    local count = output_end - output_start + 1
    visual_yank_lines(output_start, output_end, ('Copied %d lines of output to clipboard'):format(count))
  elseif mode_key == 'm' then
    vim.schedule(start_manual_stepper)
  elseif mode_key == 'v' then
    vim.schedule(function()
      vim.api.nvim_win_set_cursor(0, { anchor_end, 0 })
      vim.cmd('normal! V')
      vim.api.nvim_win_set_cursor(0, { last_prompt_top, 0 })
    end)
  end
end

local ty_bindings = {
  { 'y', 'Last input + output block' },
  { 'l', 'Last input line + output block' },
  { 'i', 'Last input block only' },
  { 'c', 'Last command only (stripped prompt)' },
  { 'o', 'Last output only' },
  { 'm', 'Manual (interactive block stepper)' },
  { 'v', 'Free Visual Line selection' },
}

for _, item in ipairs(ty_bindings) do
  local key, desc = item[1], item[2]
  vim.keymap.set('n', '<leader>ty' .. key, function()
    term_yank_action(key)
  end, { desc = desc })
end

-- Universal Ctrl+Shift+C (copy) and Ctrl+Shift+V (paste) across all modes
vim.keymap.set('x', '<C-S-c>', '"+y', { desc = 'Copy selection to system clipboard' })
vim.keymap.set('n', '<C-S-c>', '"+yy', { desc = 'Copy current line to system clipboard' })

vim.keymap.set('n', '<C-S-v>', '"+p', { desc = 'Paste from system clipboard' })
vim.keymap.set('x', '<C-S-v>', '"+P', { desc = 'Paste from system clipboard' })
vim.keymap.set('i', '<C-S-v>', '<C-r><C-o>+', { desc = 'Paste from system clipboard' })
vim.keymap.set('c', '<C-S-v>', '<C-r>+', { desc = 'Paste from system clipboard' })
vim.keymap.set('t', '<C-S-v>', function()
  local text = vim.fn.getreg('+')
  if text ~= '' then
    -- Wrap in bracketed paste sequences so Zsh treats multi-line paste as a single block (matching Normal-mode p)
    vim.api.nvim_chan_send(vim.bo.channel, '\27[200~' .. text .. '\27[201~')
  end
end, { desc = 'Paste from system clipboard in terminal' })

-- Universal Ctrl+Shift+C (copy) and Ctrl+Shift+V (paste) across all modes
vim.keymap.set('x', '<C-S-c>', '"+y', { desc = 'Copy selection to system clipboard' })
vim.keymap.set('n', '<C-S-c>', '"+yy', { desc = 'Copy current line to system clipboard' })

vim.keymap.set('n', '<C-S-v>', '"+p', { desc = 'Paste from system clipboard' })
vim.keymap.set('x', '<C-S-v>', '"+P', { desc = 'Paste from system clipboard' })
vim.keymap.set('i', '<C-S-v>', '<C-r><C-o>+', { desc = 'Paste from system clipboard' })
vim.keymap.set('c', '<C-S-v>', '<C-r>+', { desc = 'Paste from system clipboard' })
vim.keymap.set('t', '<C-S-v>', function()
  local text = vim.fn.getreg('+')
  if text ~= '' then
    -- Wrap in bracketed paste sequences so Zsh treats multi-line paste as a single block (matching Normal-mode p)
    vim.api.nvim_chan_send(vim.bo.channel, '\27[200~' .. text .. '\27[201~')
  end
end, { desc = 'Paste from system clipboard in terminal' })
