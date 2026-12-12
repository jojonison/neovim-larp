local a,f=vim.api,vim.fn
local M={}
local current=a.nvim_get_current_tabpage
local tabs=a.nvim_list_tabpages
local function eligible(b)
    if not a.nvim_buf_is_valid(b) then return false end
    local o=vim.bo[b]
    return o.buflisted and o.buftype=='' and o.filetype~='netrw'
        and (o.modified or a.nvim_buf_get_name(b)~='')
end
function M.files(t)
    return vim.tbl_filter(eligible,vim.t[t or current()].members or {})
end
function M.add(b,t)
    if M.loading or not eligible(b) then return end
    t=t or current()
    local list=M.files(t)
    if not vim.tbl_contains(list,b) then
        table.insert(list,b)
        vim.t[t].members=list
    end
end
local function enter()
    if M.loading then return end
    local b=a.nvim_get_current_buf()
    if eligible(b) then
        M.add(b)
        if vim.t.focus~=b then vim.t.previous=vim.t.focus; vim.t.focus=b end
    end
end
a.nvim_create_autocmd({'BufEnter','BufFilePost','BufModifiedSet'},{callback=enter})
a.nvim_create_autocmd('BufDelete',{callback=function(e)
    for _,t in ipairs(tabs()) do
        vim.t[t].members=vim.tbl_filter(function(b) return b~=e.buf end,vim.t[t].members or {})
    end
end})
a.nvim_create_autocmd('VimEnter',{callback=function()
    for _,file in ipairs(f.argv()) do M.add(f.bufnr(file)) end
    enter()
end})
enter()
local function empty(t)
    if vim.t[t].label or #M.files(t)>0 then return false end
    for _,w in ipairs(a.nvim_tabpage_list_wins(t)) do
        local o=vim.bo[a.nvim_win_get_buf(w)]
        if o.modified or o.buftype~='' then return false end
    end
    return true
end
local function cleanup()
    if M.loading then return end
    for _,t in ipairs(tabs()) do
        if t~=current() and empty(t) then vim.cmd(a.nvim_tabpage_get_number(t)..'tabclose') end
    end
end
a.nvim_create_autocmd('TabEnter',{callback=function()
    if not M.loading then vim.schedule(cleanup) end
end})
local function jump(i)
    local list=tabs()
    if list[i] then a.nvim_set_current_tabpage(list[i])
    elseif i==#list+1 and not empty(list[#list]) then vim.cmd('$tabnew') end
end
function _G.WorkspaceJump(i) vim.schedule(function() jump(i) end) end
local function dirty(t)
    for _,b in ipairs(M.files(t)) do if vim.bo[b].modified then return true end end
end
function M.bar()
    local list=tabs()
    local bar,width='',0
    local function item(i,label,active)
        width=width+f.strdisplaywidth(label)+2
        bar=bar..(active and '%#TabLineSel#' or '%#TabLine#')..'%'..i..'@v:lua.WorkspaceJump@ '..label:gsub('%%','%%%%')..' %X'
    end
    for i,t in ipairs(list) do
        local name=vim.t[t].label
        local label=empty(t) and '+' or tostring(i)
        if name and (t==current() or #list*18<vim.o.columns/2) then
            label=label..' '..f.strcharpart(f.strtrans(name),0,12)
        end
        item(i,label..(dirty(t) and '•' or ''),t==current())
    end
    if not empty(list[#list]) then item(#list+1,'+',false) end
    return bar..'%#TabLineFill# │ ',width+3
end
function M.shared(b)
    for _,t in ipairs(tabs()) do
        if t~=current() and vim.tbl_contains(M.files(t),b) then return true end
    end
end
function M.detach(b)
    local list=vim.tbl_filter(function(x) return x~=b end,M.files())
    vim.t.members=list
    local replacement=list[1]
    for _,w in ipairs(a.nvim_tabpage_list_wins(0)) do
        if a.nvim_win_get_buf(w)==b then
            replacement=replacement or a.nvim_create_buf(true,false)
            a.nvim_win_set_buf(w,replacement)
        end
    end
    vim.t.members=list
    vim.cmd.redrawtabline()
end
local function map(k,cb) vim.keymap.set('n',k,cb) end
for i=1,9 do map('<leader>w'..i,function() jump(i) end) end
for k,d in pairs({j=1,k=-1}) do
    map('<M-'..k..'>',function() jump(f.tabpagenr()+d) end)
    map('<M-'..k:upper()..'>',function()
        local b=a.nvim_get_current_buf()
        local i=f.tabpagenr()+d
        if not eligible(b) or i<1 then return end
        local target=tabs()[i]
        if not target then
            vim.cmd('$tabnew')
            target=current()
            vim.cmd('tabprevious')
        end
        M.add(b,target)
        M.detach(b)
        a.nvim_set_current_tabpage(target)
        require('config.buffers').select(b)
    end)
end
map('<leader>wn',function() jump(#tabs()+1) end)
map('<leader>wa',function()
    local name=vim.trim(f.input('Workspace name: ',vim.t.label or ''))
    vim.t.label=name~='' and name or nil
    vim.cmd.redrawtabline()
end)
map('<leader>ww',function()
    local list=tabs()
    if not empty(list[#list]) then table.insert(list,0) end
    vim.ui.select(list,{prompt='Workspaces',format_item=function(t)
        if t==0 then return '+ New workspace' end
        local files=vim.tbl_map(function(b) return f.fnamemodify(a.nvim_buf_get_name(b),':~:.') end,M.files(t))
        return ('%d %s (%d) %s'):format(a.nvim_tabpage_get_number(t),vim.t[t].label or '',#files,table.concat(files,', '))
    end},function(t) if t==0 then jump(#tabs()+1) elseif t then a.nvim_set_current_tabpage(t) end end)
end)
map('<leader>wx',function()
    if dirty(current()) then return vim.notify('Save changes first') end
    if #tabs()==1 then vim.cmd('$tabnew | tabprevious') end
    vim.cmd('tabclose')
end)
return M
