local themes=require('config.themes')
local a, fn = vim.api, vim.fn
local path = fn.stdpath('state')..'/appearance.json'
local ok, prefs = pcall(function() return vim.json.decode(table.concat(fn.readfile(path))) end)
if not ok or type(prefs) ~= 'table' then prefs = {} end
vim.o.termguicolors = true
vim.g.gruvbox_italic = 1
vim.opt.fillchars:append({eob=' '})
vim.o.laststatus = 3
vim.o.showmode = false
local transparent = prefs.transparent == true
local base = {}
-- Keep labels readable even when a theme uses reverse video or low contrast.
local function luminance(rgb)
    if type(rgb)=='string' then rgb=tonumber(rgb:sub(2),16) end
    local function channel(shift)
        local v=bit.band(bit.rshift(rgb,shift),255)/255
        return v<=0.04045 and v/12.92 or ((v+0.055)/1.055)^2.4
    end
    return 0.2126*channel(16)+0.7152*channel(8)+0.0722*channel(0)
end
local function paint()
    local dark = vim.o.background == 'dark'
    local classic = vim.g.colors_name == 'gruvbox' and dark
    local function color(name,key,fallback)
        if classic and name~='Normal' then return fallback end
        return (base[name] or {})[key] or fallback
    end
    local fg = color('Normal','fg',dark and '#ebdbb2' or '#242424')
    local bg = color('Normal','bg',dark and '#282828' or '#ffffff')
    local panel = color('CursorLine','bg',dark and '#32302f' or '#eeeeee')
    local selected = color('Visual','bg',dark and '#504945' or '#ccddee')
    local accent = color('Function','fg',classic and '#fabd2f' or fg)
    local function hi(name,f,b)
        if not classic and b~='NONE' and name~='Normal' then
            local x,y=luminance(f),luminance(b)
            if (math.max(x,y)+0.05)/(math.min(x,y)+0.05)<3 then
                f=y>0.179 and '#101010' or '#fafafa'
            end
        end
        a.nvim_set_hl(0,name,{fg=f,bg=b})
    end
    local canvas = transparent and 'NONE' or bg
    for _,name in ipairs({'Normal','NormalNC','SignColumn','EndOfBuffer'}) do hi(name,fg,canvas) end
    hi('NormalFloat',fg,panel)
    hi('FloatBorder',classic and '#d79921' or accent,panel)
    hi('WinSeparator',color('Comment','fg','#665c54'),'NONE')
    hi('CursorLineNr',accent,'NONE')
    for _,name in ipairs({'WinBar','WinBarNC'}) do hi(name,fg,canvas) end
    for _,name in ipairs({'IslandFileActive','TabLineSel'}) do
        hi(name,classic and accent or color('Visual','fg',fg),selected)
    end
    for _,name in ipairs({'IslandFile','TabLine'}) do hi(name,classic and '#bdae93' or fg,panel) end
    hi('TabLineFill',classic and '#a89984' or fg,classic and '#1d2021' or bg)
    hi('StatusLine',fg,panel)
    local red=color('DiagnosticError','fg','#fb4934')
    local green=color('String','fg','#b8bb26')
    local blue=color('DiagnosticInfo','fg','#83a598')
    local yellow=color('DiagnosticWarn','fg','#fabd2f')
    for key,c in pairs({E=red,W=yellow,I=blue,H=color('DiagnosticHint','fg','#8ec07c')}) do
        hi('IslandDiag'..key,c,panel)
    end
    for key,c in pairs({Add=green,Change=yellow,Delete=red}) do hi('IslandGit'..key,c,'NONE') end
    for key,c in pairs({Normal=accent,Insert=green,Visual=color('Statement','fg','#d3869b'),Terminal=blue}) do
        hi('Island'..key,bg,c)
    end
    for key,c in pairs({Gold=accent,Blue=blue,Green=green,Red=red,
        Orange=classic and '#fe8019' or yellow,Aqua=color('DiagnosticHint','fg','#8ec07c'),
        Guide=color('Comment','fg','#928374')}) do hi('Tree'..key,c,'NONE') end
    a.nvim_set_hl(0,'TreeFolder',{fg=accent,bold=true})
    a.nvim_set_hl(0,'TreeCurrent',{fg=blue,bold=true,underline=true})
    hi('TreeCursor',fg,panel)
    require('config.syntax').highlights()
end
local function capture()
    -- Resolve each link by name. The bulk lookup on 0.9 can return
    -- a link alias instead of the underlying color for Normal.
    base={}
    for _,name in ipairs({'Normal','CursorLine','Visual','Function','Comment',
        'DiagnosticError','DiagnosticInfo','DiagnosticWarn','DiagnosticHint','String','Statement'}) do
        base[name]=a.nvim_get_hl(0,{name=name,link=false})
    end
    paint()
end
a.nvim_create_autocmd('ColorScheme',{callback=capture})
local function apply(name,background)
    if not vim.tbl_contains(fn.getcompletion('','color'),name) then return false end
    return pcall(function()
        vim.o.background=background
        vim.cmd.colorscheme(name)
        -- Rosé Pine reports the family name for all three variants.
        if name:match('^rose%-pine%-') then vim.g.colors_name=name end
    end)
end
if not apply(prefs.theme,prefs.background=='light' and 'light' or 'dark') then
    if not apply('gruvbox','dark') then apply('habamax','dark') end
end
local function save()
    local data={theme=vim.g.colors_name,background=vim.o.background,transparent=transparent}
    local tmp=path..'.'..fn.getpid()
    local success,result=pcall(fn.writefile,{vim.json.encode(data)},tmp)
    if not success or result~=0 or fn.rename(tmp,path)~=0 then vim.notify('Cannot save appearance') end
end
vim.keymap.set('n','<leader>ut',function() transparent=not transparent; paint(); save() end)
vim.keymap.set('n','<leader>ub',function()
    local requested=vim.o.background=='dark' and 'light' or 'dark'
    local next_theme=themes.switch(vim.g.colors_name,requested)
    if not next_theme then return vim.notify('This theme fixes its background') end
    if apply(next_theme,requested) then
        if vim.o.background~=requested then vim.notify('This theme fixes its background') end
        save()
    end
end)
vim.keymap.set('n','<leader>uc',function() require('config.appearance').open(apply,save) end)
vim.keymap.set('n','<leader>uC',function() require('config.appearance').open(apply,save,true) end)
local modes = { n='Normal', i='Insert', t='Terminal', v='Visual', V='Visual', ['\22']='Visual' }
vim.api.nvim_create_autocmd('DiagnosticChanged',{callback=function(event)
    local counts,parts={},{}
    for _,d in ipairs(vim.diagnostic.get(event.buf)) do
        counts[d.severity]=(counts[d.severity] or 0)+1
    end
    for i,key in ipairs({'E','W','I','H'}) do
        if counts[i] then table.insert(parts,'%#IslandDiag'..key..'# '..key..' '..counts[i]..' %*') end
    end
    vim.b[event.buf].issues=table.concat(parts)
    vim.cmd.redrawstatus()
end})
function _G.IslandStatus()
    local code = vim.fn.mode()
    local mode = modes[code] or 'Normal'
    local label = modes[code] or ({c='Command',R='Replace'})[code] or code
    return '%#Island'..mode..'#  '..label:upper()..'  %*  %f %m%r%='
        ..(vim.g.searching and ' Searching… ' or '')
        ..(vim.b.branch or ''):gsub('%%','%%%%')..'  '..(vim.b.issues or '')..'    %y    %l:%c   %p%%  '
end
vim.o.statusline = '%!v:lua.IslandStatus()'
for _, method in ipairs({'textDocument/hover','textDocument/signatureHelp'}) do
    vim.lsp.handlers[method] = vim.lsp.with(vim.lsp.handlers[method], {border='rounded'})
end
vim.diagnostic.config({float={border='rounded'}})
