return {
  'nvim-telescope/telescope-file-browser.nvim',
  dependencies = {
    'nvim-telescope/telescope.nvim',
    'nvim-lua/plenary.nvim',
  },
  keys = {
    {
      '<leader>e',
      function()
        local dir = vim.bo.buftype == '' and vim.fn.expand('%:p:h') or vim.fn.getcwd()
        if dir == '' or vim.fn.isdirectory(dir) == 0 then
          dir = vim.fn.getcwd()
        end
        require('telescope').extensions.file_browser.file_browser({
          path = dir,
          cwd = dir,
          respect_gitignore = false,
          hidden = true,
          grouped = true,
          previewer = true,
          initial_mode = 'insert',
        })
      end,
      desc = 'File [E]xplorer (path browser)',
    },
  },
  config = function()
    require('telescope').load_extension('file_browser')
  end,
}
