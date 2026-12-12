vim.opt.number = true
vim.opt.cursorline = true
vim.opt.relativenumber = true
vim.opt.shiftwidth = 4



vim.opt.path:append('**')

if vim.fn.executable('rg') == 1 then
    vim.opt.grepprg = 'rg --vimgrep'
    vim.opt.grepformat = '%f:%l:%c:%m'
end

-- Neovim 0.9's Zig ftplugin expects JSON from zig env. Zig 0.17 emits ZON.
local zig = vim.fn.exepath('zig')
local zig_path = zig ~= '' and vim.loop.fs_realpath(zig)
if zig_path then
    local std = vim.fs.dirname(zig_path) .. '/lib/std'
    vim.g.zig_std_dir = vim.fn.isdirectory(std) == 1 and std or ''
end
vim.g.zig_fmt_autosave = false

vim.opt.mouse = 'a'
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.undofile = true
if not pcall(vim.fn.mkdir, vim.fn.stdpath('state') .. '/undo', 'p', 448) then vim.opt.undofile = false end
