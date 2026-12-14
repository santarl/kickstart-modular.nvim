vim.g.colors_name = 'noctalia'
package.loaded['matugen'] = nil
local ok, matugen = pcall(require, 'matugen')
if ok then
  matugen.setup()
end
