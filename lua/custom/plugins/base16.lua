return {
  'RRethy/base16-nvim',
  priority = 1000,
  config = function()
    vim.cmd.colorscheme('noctalia')

    vim.keymap.set('n', '<leader>sc', function()
      local pickers = require('telescope.pickers')
      local finders = require('telescope.finders')
      local conf = require('telescope.config').values
      local actions = require('telescope.actions')
      local action_state = require('telescope.actions.state')

      local themes = vim.fn.getcompletion('', 'color')
      themes = vim.tbl_filter(function(t) return t ~= 'noctalia' end, themes)
      table.insert(themes, 1, 'noctalia')

      local current = vim.g.colors_name or 'noctalia'
      local applied = false

      local function preview(prompt_bufnr)
        local entry = action_state.get_selected_entry()
        if entry then
          pcall(vim.cmd.colorscheme, entry[1])
        end
      end

      pickers.new({}, {
        prompt_title = 'Colorscheme',
        finder = finders.new_table({ results = themes }),
        sorter = conf.generic_sorter({}),
        attach_mappings = function(prompt_bufnr, map)
          local function move_and_preview(move_fn)
            return function()
              move_fn(prompt_bufnr)
              preview(prompt_bufnr)
            end
          end

          map({ 'i', 'n' }, '<Down>', move_and_preview(actions.move_selection_next))
          map({ 'i', 'n' }, '<Up>', move_and_preview(actions.move_selection_previous))
          map({ 'i', 'n' }, '<C-n>', move_and_preview(actions.move_selection_next))
          map({ 'i', 'n' }, '<C-p>', move_and_preview(actions.move_selection_previous))
          map('n', 'j', move_and_preview(actions.move_selection_next))
          map('n', 'k', move_and_preview(actions.move_selection_previous))
          map('n', 'gg', move_and_preview(actions.move_to_top))
          map('n', 'G', move_and_preview(actions.move_to_bottom))

          actions.select_default:replace(function()
            applied = true
            actions.close(prompt_bufnr)
            preview(prompt_bufnr)
          end)

          actions.close:enhance({
            post = function()
              if not applied then
                pcall(vim.cmd.colorscheme, current)
              end
            end,
          })

          return true
        end,
      }):find()
    end, { desc = '[S]earch [C]olorscheme' })
  end,
}
