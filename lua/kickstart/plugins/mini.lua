return {
  { -- Collection of various small independent plugins/modules
    'echasnovski/mini.nvim',
    config = function()
      -- Better Around/Inside textobjects
      require('mini.ai').setup { n_lines = 500 }

      -- Add/delete/replace surroundings (brackets, quotes, etc.)
      require('mini.surround').setup()

      -- Simple and easy statusline
      local statusline = require 'mini.statusline'
      statusline.setup {
        use_icons = vim.g.have_nerd_font,
        content = {
          active = function()
            local mode, mode_hl = statusline.section_mode { trunc_width = 0 }
            local git = statusline.section_git { trunc_width = 40 }
            local diff = statusline.section_diff { trunc_width = 75 }
            local diagnostics = statusline.section_diagnostics { trunc_width = 75 }
            local lsp = statusline.section_lsp { trunc_width = 75 }
            local filename = statusline.section_filename { trunc_width = 140 }
            local fileinfo = statusline.section_fileinfo { trunc_width = 120 }
            local location = statusline.section_location { trunc_width = 75 }
            local search = statusline.section_searchcount { trunc_width = 75 }
            return statusline.combine_groups {
              { hl = mode_hl, strings = { mode } },
              { hl = 'MiniStatuslineDevinfo', strings = { git, diff, diagnostics, lsp } },
              '%<',
              { hl = 'MiniStatuslineFilename', strings = { filename } },
              '%=',
              { hl = 'MiniStatuslineFileinfo', strings = { fileinfo } },
              { hl = mode_hl, strings = { search, location } },
            }
          end,
        },
      }

      ---@diagnostic disable-next-line: duplicate-set-field
      statusline.section_location = function()
        return '%2l:%-2v'
      end

      -- Unified mini.map docked over a reserved right split (shrinks viewport, works in term & code)
      local map = require 'mini.map'
      local map_width = 7
      local pad_win = nil
      local pad_buf = nil
      local code_enabled = true
      local term_enabled = false
      local syncing = false

      local function is_map_enabled(buf)
        buf = buf or 0
        if vim.b[buf].minimap_enabled ~= nil then
          return vim.b[buf].minimap_enabled
        end
        if vim.bo[buf].buftype == 'terminal' then
          return term_enabled
        end
        return code_enabled
      end

      map.setup {
        symbols = {
          encode = map.gen_encode_symbols.dot '4x2',
          scroll_line = '▪',
          scroll_view = '┃',
        },
        window = {
          width = map_width,
          winblend = 0,
          show_integration_count = false,
          focusable = false,
        },
      }

      local function close_pad()
        if pad_win and vim.api.nvim_win_is_valid(pad_win) then
          pcall(vim.api.nvim_win_close, pad_win, true)
        end
        pad_win = nil
      end

      local function sync_map()
        if syncing then
          return
        end
        syncing = true

        local bt = vim.bo.buftype
        local valid_buf = is_map_enabled(0) and (bt == 'terminal' or (bt == '' and vim.api.nvim_buf_get_name(0) ~= ''))

        if not valid_buf then
          MiniMap.close()
          close_pad()
          syncing = false
          return
        end

        if not (pad_win and vim.api.nvim_win_is_valid(pad_win)) then
          if not (pad_buf and vim.api.nvim_buf_is_valid(pad_buf)) then
            pad_buf = vim.api.nvim_create_buf(false, true)
            vim.bo[pad_buf].buftype = 'nofile'
            vim.bo[pad_buf].bufhidden = 'hide'
            vim.bo[pad_buf].swapfile = false
          end
          local prev_win = vim.api.nvim_get_current_win()
          vim.cmd('botright vsplit')
          pad_win = vim.api.nvim_get_current_win()
          vim.api.nvim_win_set_buf(pad_win, pad_buf)
          vim.api.nvim_win_set_width(pad_win, map_width + 1)
          vim.wo[pad_win].winfixwidth = true
          vim.wo[pad_win].number = false
          vim.wo[pad_win].relativenumber = false
          vim.wo[pad_win].signcolumn = 'no'
          vim.wo[pad_win].foldcolumn = '0'
          vim.wo[pad_win].cursorline = false
          vim.wo[pad_win].wrap = false
          vim.wo[pad_win].fillchars = 'eob: ,vert: '
          vim.api.nvim_set_current_win(prev_win)
        end

        MiniMap.open()
        syncing = false
      end

      vim.keymap.set('n', '<leader>tm', function()
        local next_state = not is_map_enabled(0)
        vim.b[0].minimap_enabled = next_state
        if vim.bo.buftype == 'terminal' then
          term_enabled = next_state
        else
          code_enabled = next_state
        end
        sync_map()
      end, { desc = '[T]oggle [M]inimap' })

      -- Rebuild minimap after compositor fullscreen / window resize settles
      local resize_timer = vim.uv.new_timer()
      vim.api.nvim_create_autocmd('VimResized', {
        callback = function()
          if not is_map_enabled(0) then
            return
          end
          resize_timer:stop()
          resize_timer:start(120, 0, vim.schedule_wrap(function()
            if not is_map_enabled(0) then
              return
            end
            if pad_win and vim.api.nvim_win_is_valid(pad_win) then
              vim.api.nvim_win_set_width(pad_win, map_width + 1)
            end
            local bt = vim.bo.buftype
            if bt == 'terminal' or (bt == '' and vim.api.nvim_buf_get_name(0) ~= '') then
              MiniMap.close()
              MiniMap.open()
            end
          end))
        end,
      })

      -- Refresh minimap once whenever a terminal command finishes (OSC 7 / OSC 133 prompt emission)
      vim.api.nvim_create_autocmd('TermRequest', {
        callback = function()
          if is_map_enabled(0) and vim.bo.buftype == 'terminal' then
            vim.schedule(function()
              pcall(MiniMap.refresh)
            end)
          end
        end,
      })

      vim.api.nvim_create_autocmd({ 'BufEnter', 'TermOpen' }, {
        callback = function()
          if syncing then
            return
          end
          if pad_win and vim.api.nvim_get_current_win() == pad_win then
            vim.cmd('wincmd p')
            return
          end
          vim.schedule(sync_map)
        end,
      })
    end,
  },
}
-- vim: ts=2 sts=2 sw=2 et
