vim.opt.termguicolors = true
vim.opt.background = 'dark'
vim.g.gruvbox_italic = 1
if not pcall(vim.cmd.colorscheme, 'gruvbox') then vim.cmd.colorscheme('habamax') end
vim.opt.fillchars:append({ eob = ' ' })
vim.opt.laststatus = 3
vim.opt.showmode = false
local transparent = true
local function paint()
    local function hi(name, fg, bg)
        vim.api.nvim_set_hl(0, name, { fg = fg, bg = bg })
    end
    for _, name in ipairs({'Normal','NormalNC','SignColumn','EndOfBuffer'}) do
        hi(name, '#ebdbb2', transparent and 'NONE' or '#282828')
    end
    hi('NormalFloat','#ebdbb2','#32302f')
    hi('FloatBorder','#d79921','#32302f')
    hi('WinSeparator','#665c54','NONE')
    hi('WinBar','#a89984',transparent and 'NONE' or '#282828')
    hi('WinBarNC','#a89984',transparent and 'NONE' or '#282828')
    hi('IslandFileActive','#fabd2f','#504945')
    hi('IslandFile','#bdae93','#32302f')
    hi('CursorLineNr','#fabd2f','NONE')
    hi('TabLineFill','#a89984','#1d2021')
    hi('TabLine','#bdae93','#32302f')
    hi('TabLineSel','#fabd2f','#504945')
    hi('StatusLine','#ebdbb2','#32302f')
    for key,color in pairs({E='#fb4934',W='#fabd2f',I='#83a598',H='#8ec07c'}) do
        hi('IslandDiag'..key,color,'#32302f')
    end
    hi('IslandNormal','#282828','#fabd2f')
    hi('IslandInsert','#282828','#b8bb26')
    hi('IslandVisual','#282828','#d3869b')
    hi('IslandTerminal','#282828','#83a598')
end
paint()
vim.keymap.set('n','<leader>ut',function() transparent = not transparent; paint() end)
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
