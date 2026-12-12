local a, fn = vim.api, vim.fn
local function files()
    local list = {}
    for _, b in ipairs(fn.getbufinfo({buflisted=1})) do
        if vim.bo[b.bufnr].buftype == '' and (b.name ~= '' or b.changed == 1) then
            table.insert(list,b.bufnr)
        end
    end
    return list
end

local function select_file(b)
    if not b then return end
    if vim.bo.buftype == 'terminal' then
        vim.cmd('wincmd p')
        if vim.bo.buftype == 'terminal' then vim.cmd('aboveleft new') end
    end
    a.nvim_set_current_buf(b)
end
local function close(b)
    if not a.nvim_buf_is_valid(b) then return end
    if vim.bo[b].modified then return vim.notify('Save your changes first') end
    local replacement
    for _, other in ipairs(files()) do
        if other ~= b then replacement = other end
    end
    for _, w in ipairs(fn.win_findbuf(b)) do
        replacement = replacement or a.nvim_create_buf(true,false)
        a.nvim_win_set_buf(w,replacement)
    end
    if a.nvim_buf_is_valid(b) then vim.cmd('bdelete '..b) end
end
function _G.IslandSelect(b) select_file(b) end
function _G.IslandClose(b) close(b) end

function _G.IslandBar()
    local list, names, counts = files(), {}, {}
    local active = fn.index(list,a.nvim_get_current_buf()) + 1
    for i,b in ipairs(list) do
        local name = fn.fnamemodify(a.nvim_buf_get_name(b),':t')
        names[i] = name ~= '' and name or '[new]'
        counts[names[i]] = (counts[names[i]] or 0)+1
    end
    local slots = math.max(1,math.floor((vim.o.columns-6)/24))
    local first = math.max(1,active-slots+1)
    local last = math.min(#list,first+slots-1)
    local bar = first > 1 and ' < ' or ''
    for i=first,last do
        local b, name = list[i],names[i]
        if counts[name]>1 then name = fn.fnamemodify(a.nvim_buf_get_name(b),':~:.') end
        if fn.strdisplaywidth(name)>14 then name = '…'..fn.strcharpart(name,math.max(0,fn.strchars(name)-13)) end
        bar = bar..(active==i and '%#TabLineSel#' or '%#TabLine#')
            ..'%'..b..'@v:lua.IslandSelect@ '..i..' '..name:gsub('%%','%%%%')
            ..(vim.bo[b].modified and ' •' or '')..'%X%'..b..'@v:lua.IslandClose@ × %X%#TabLineFill# '
    end
    return bar..(last<#list and ' >' or '')
end
vim.o.showtabline = 2
vim.o.tabline = '%!v:lua.IslandBar()'

local function refresh_islands()
    local panes, names, duplicates = {}, {}, {}
    for _, win in ipairs(a.nvim_tabpage_list_wins(0)) do
        local buf = a.nvim_win_get_buf(win)
        if a.nvim_win_get_config(win).relative == '' and vim.bo[buf].buftype == ''
            and vim.bo[buf].filetype ~= 'netrw' then
            local path = a.nvim_buf_get_name(buf)
            local name = path == '' and '[new]' or fn.fnamemodify(path, ':t')
            if names[name] and names[name] ~= buf then duplicates[name] = true end
            names[name] = buf
            table.insert(panes, {win=win, buf=buf, path=path, name=name})
        elseif vim.wo[win].winbar:find('%%#IslandFile') then
            vim.wo[win].winbar = ''
        end
    end
    for _, pane in ipairs(panes) do
        local win, buf, name = pane.win, pane.buf, pane.name
        local bar = ''
        if #panes > 1 then
            if duplicates[name] then
                name = pane.path == '' and name..' '..buf or fn.fnamemodify(pane.path, ':~:.')
            end
            local group = win == a.nvim_get_current_win() and 'IslandFileActive' or 'IslandFile'
            local flags = [[%{&modified ? ' •' : ''}%{&readonly ? ' RO' : ''}]]
            bar = ' %#'..group..'# %<'..fn.strtrans(name):gsub('%%','%%%%')..flags..' %*'
        end
        if vim.wo[win].winbar ~= bar then vim.wo[win].winbar = bar end
    end
end

-- Wait for split creation, buffer switches and window teardown to settle.
local pending = false
local function queue_islands()
    if pending then return end
    pending = true
    vim.schedule(function()
        pending = false
        refresh_islands()
    end)
end
local group = a.nvim_create_augroup('FileIslands', {clear=true})
a.nvim_create_autocmd({'WinNew','WinEnter','WinClosed','TabEnter','BufWinEnter',
    'BufEnter','BufFilePost','FileType','TermOpen'},
    {group=group, callback=queue_islands})
a.nvim_create_autocmd('OptionSet', {group=group, pattern='buftype', callback=queue_islands})

a.nvim_create_autocmd({'BufModifiedSet','BufEnter','BufFilePost'}, {callback=function() vim.cmd.redrawtabline() end})
local function map(key,action) vim.keymap.set('n',key,action) end
for i=1,9 do map('<leader>'..i,function() select_file(files()[i]) end) end
for key,step in pairs({H=-1,L=1}) do
    map(key,function()
        local list = files()
        if #list>0 then select_file(list[(fn.index(list,a.nvim_get_current_buf())+step)%#list+1]) end
    end)
end
map('<leader>bb','<C-^>')
map('<leader>bd',function() if vim.bo.buftype=='' then close(a.nvim_get_current_buf()) end end)
map('<leader>bo',function()
    if vim.bo.buftype~='' then return end
    for _,b in ipairs(files()) do
        if b~=a.nvim_get_current_buf() and not vim.bo[b].modified then close(b) end
    end
end)
map('<leader>e',function() vim.cmd.Ex(fn.fnameescape(fn.getcwd())) end)
for k,cmd in pairs({sv='vsplit',sh='split',se='wincmd =',sx='close'}) do
    map('<leader>'..k,'<Cmd>'..cmd..'<CR>')
end
for k in ('hjkl'):gmatch('.') do map('<C-'..k..'>','<C-w>'..k) end
return {files=files,select=select_file}
