-- Run from the config root with nvim -l tests/themes.lua.
-- Keep state, caches and saved preferences separate from real sessions.
local tmp = vim.fn.tempname()
vim.env.XDG_STATE_HOME = tmp .. '/state'
vim.env.XDG_CACHE_HOME = tmp .. '/cache'
vim.fn.mkdir(vim.fn.stdpath('state'), 'p')
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local function hl(name)
    return vim.api.nvim_get_hl(0, {name=name, link=false})
end

local expected = {
    ['tokyonight-night']=0x1a1b26, ['tokyonight-storm']=0x24283b,
    ['tokyonight-moon']=0x222436, ['tokyonight-day']=0xe1e2e7,
    darcula=0x2b2b2b, dracula=0x282a36,
    ['catppuccin-mocha']=0x1e1e2e, ['catppuccin-macchiato']=0x24273a,
    ['catppuccin-frappe']=0x303446, ['catppuccin-latte']=0xeff1f5,
    ['gruvbox-dark']=0x282828, ['gruvbox-light']=0xfbf1c7,
    nord=0x2e3440, onedark=0x282c34,
    ['rose-pine-main']=0x191724, ['rose-pine-moon']=0x232136, ['rose-pine-dawn']=0xfaf4ed,
}
local native
vim.api.nvim_create_autocmd('ColorScheme', {callback=function() native=hl('Normal') end})
vim.g.mapleader=' '
require('config.theme')
local themes = require('config.themes').list(false)
assert(#themes == 17)
local function check(t)
    vim.o.background=t.bg
    vim.cmd.colorscheme(t.name)
    local key=t.name=='gruvbox' and t.name..'-'..t.bg or t.name
    local normal=hl('Normal')
    assert(vim.o.background==t.bg and normal.bg==expected[key],key..' background')
    assert(normal.fg==native.fg and normal.bg==native.bg,key..' palette')
    for _,name in ipairs({'TreeFolder','TreeGuide','TreeCurrent','TreeBlue','@function.call','@parameter'}) do
        assert(hl(name).fg,key..' '..name)
    end
    for _,name in ipairs({'NormalNC','SignColumn','EndOfBuffer','WinBar'}) do
        assert(hl(name).bg==normal.bg,key..' '..name)
    end
    for _,name in ipairs({'IslandNormal','IslandFileActive','StatusLine','NormalFloat'}) do
        local style=hl(name)
        assert(style.fg and style.bg and style.fg~=style.bg,key..' '..name)
    end
end
for _,t in ipairs(themes) do check(t) end
for i=#themes,1,-1 do check(themes[i]) end
vim.fn.feedkeys(' ut','xt')
assert(hl('Normal').bg==nil,'transparent background')
vim.fn.feedkeys(' ut','xt')
assert(hl('Normal').bg==native.bg,'restored background')
vim.fn.delete(tmp,'rf')
print('All 17 palettes passed in both directions')
