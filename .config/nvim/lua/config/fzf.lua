-- ~/.config/nvim/lua/config/fzf.lua

local ok, fzf = pcall(require, 'fzf-lua')
if not ok then return end

-- builtin previewer: image rendering via the first available tool ( chafa > viu ); {file} = previewed file path
-- chafa -f symbols / viu -b = plain unicode output; viu has no svg support; animated gif / webp loop until the preview changes
local image_previewers = {
  { bin = 'chafa', cmd = { 'chafa', '-f', 'symbols', '{file}' }, exts = { 'png', 'jpg', 'jpeg', 'gif', 'webp', 'svg' } },
  { bin = 'viu',   cmd = { 'viu', '-b', '{file}' },              exts = { 'png', 'jpg', 'jpeg', 'gif', 'webp'        } },
}

local extensions = {}
for _, p in ipairs( image_previewers ) do
  if vim.fn.executable( p.bin ) == 1 then
    for _, ext in ipairs( p.exts ) do extensions[ext] = p.cmd end
    break
  end
end
if next( extensions ) then
  fzf.setup({ previewers = { builtin = { extensions = extensions } } })
end

fzf.register_ui_select()

-- vim:tabstop=2:softtabstop=2:shiftwidth=2:expandtab:filetype=lua:
