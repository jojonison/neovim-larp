local a, fn = vim.api, vim.fn
local groups=require('config.groups')
local dir = fn.stdpath('state')..'/workspaces'
local path = dir..'/'..fn.sha256(fn.getcwd())..'.json'
local disabled = #a.nvim_list_uis()==0
a.nvim_create_autocmd('StdinReadPre',{callback=function() disabled=true end})

local function filename(b)
    local name = a.nvim_buf_get_name(b)
    if vim.bo[b].filetype~='netrw' and vim.bo[b].buftype=='' and vim.bo[b].buflisted and fn.filereadable(name)==1 then return name end
end

-- Prune special windows and collapse redundant split nodes.
local function snapshot(node)
    local kind,id = unpack(node)
    if kind=='leaf' then
        local file = filename(a.nvim_win_get_buf(id))
        if not file then return end
        return {id=id,file=file, cursor=a.nvim_win_get_cursor(id), active=id==(vim.t.explorer==a.nvim_get_current_win() and vim.t.last_editor or a.nvim_get_current_win()),
            width=a.nvim_win_get_width(id), height=a.nvim_win_get_height(id)}
    end
    local children = {}
    for _,child in ipairs(id) do children[#children+1]=snapshot(child) end
    if #children<2 then return children[1] end
    return {kind=kind, children=children}
end

local function save()
    require('config.windows').restore()
    local data = {version=2,tabs={}}
    for i,t in ipairs(a.nvim_list_tabpages()) do
        local entry={label=vim.t[t].label,files={},layout=snapshot(fn.winlayout(i))}
        for _,b in ipairs(groups.files(t)) do entry.files[#entry.files+1]=filename(b) end
        local w=a.nvim_tabpage_get_win(t)
        if not filename(a.nvim_win_get_buf(w)) then w=vim.t[t].last_editor end
        local function mark(node)
            if not node then return end
            if node.file then node.active=node.id==w; node.id=nil
            else for _,child in ipairs(node.children) do mark(child) end end
        end
        mark(entry.layout)
        if entry.label or entry.layout or #entry.files>0 then
            table.insert(data.tabs,entry)
            if t==a.nvim_get_current_tabpage() then data.active=#data.tabs end
        end
    end
    if #data.tabs==0 then return end
    fn.mkdir(dir,'p',448)
    local tmp = path..'.'..fn.getpid()
    if fn.writefile({vim.json.encode(data)},tmp)==0 and fn.rename(tmp,path)==0 then return end
    fn.delete(tmp)
    error('Could not save workspace')
end

local function load()
    if fn.filereadable(path)==0 then return end
    local data = vim.json.decode(table.concat(fn.readfile(path)))
    local leaves = {}
    local function prune(node)
        if node.file then
            if fn.filereadable(node.file)==1 then
                assert(type(node.cursor)=='table' and tonumber(node.width) and tonumber(node.height))
                return node
            end
            return
        end
        assert(node.kind=='row' or node.kind=='col')
        local children={}
        for _,child in ipairs(node.children) do children[#children+1]=prune(child) end
        if #children<2 then return children[1] end
        node.children=children
        return node
    end
    local tabs={}
    local seen={}
    for i,raw in ipairs(data.tabs) do
        local entry=data.version==2 and raw or {layout=raw,files={}}
        local members={}
        local function add(file)
            if fn.filereadable(file)==1 then
                local b=fn.bufadd(file)
                vim.bo[b].buflisted=true
                if not vim.tbl_contains(members,b) then table.insert(members,b) end
                seen[file]=true
            end
        end
        for _,file in ipairs(entry.files) do add(file) end
        local function collect(node)
            if node.file then add(node.file)
            else for _,child in ipairs(node.children) do collect(child) end end
        end
        if entry.layout then entry.layout=prune(entry.layout) end
        if entry.layout then collect(entry.layout) end
        entry.members=members
        entry.selected=data.active==i
        if entry.layout or entry.label or #members>0 then table.insert(tabs,entry) end
    end
    if #tabs==0 then return end
    for _,file in ipairs(data.files or {}) do
        if not seen[file] and fn.filereadable(file)==1 then
            local b=fn.bufadd(file)
            vim.bo[b].buflisted=true
            table.insert(tabs[1].members,b)
        end
    end
    local function build(node,win)
        if node.file then
            local b=fn.bufadd(node.file)
            fn.bufload(b)
            a.nvim_win_set_buf(win,b)
            node.win=win
            table.insert(leaves,node)
            return
        end
        local wins={win}
        a.nvim_set_current_win(win)
        for i=2,#node.children do
            vim.cmd(node.kind=='row' and 'rightbelow vsplit' or 'rightbelow split')
            wins[i]=a.nvim_get_current_win()
        end
        for i,child in ipairs(node.children) do build(child,wins[i]) end
    end
    groups.loading=true
    if fn.tabpagenr('$')>1 then vim.cmd('tabonly') end
    if fn.winnr('$')>1 then vim.cmd('only') end
    local active
    for i,node in ipairs(tabs) do
        if i>1 then vim.cmd('tabnew') end
        vim.t.members=node.members
        vim.t.label=node.label
        vim.t.previous=nil
        local start=#leaves+1
        if node.layout then build(node.layout,a.nvim_get_current_win())
        else a.nvim_win_set_buf(0,node.members[1] or a.nvim_create_buf(true,false)) end
        local focus=leaves[start] and leaves[start].win or a.nvim_get_current_win()
        for j=start,#leaves do
            if leaves[j].active then
                focus=leaves[j].win
                if not data.version then active=focus end
            end
        end
        a.nvim_set_current_win(focus)
        vim.t.focus=a.nvim_get_current_buf()
        if node.selected or not active then active=focus end
    end

    for _,leaf in ipairs(leaves) do
        local w=leaf.win
        a.nvim_win_set_width(w,leaf.width)
        a.nvim_win_set_height(w,leaf.height)
        leaf.cursor[1]=math.min(leaf.cursor[1],a.nvim_buf_line_count(a.nvim_win_get_buf(w)))
        a.nvim_win_set_cursor(w,leaf.cursor)

    end
    a.nvim_set_current_win(active)
    groups.loading=false
    vim.cmd.redrawtabline()
end

local function guarded(action)
    local ok,err=pcall(action)
    groups.loading=false
    if not ok then
        disabled=true
        vim.notify('Workspace: '..tostring(err),vim.log.levels.WARN)
    end
end
a.nvim_create_autocmd('VimEnter',{callback=function()
    if not disabled and fn.argc()==0 and a.nvim_buf_get_name(0)=='' and not vim.bo.modified then guarded(load) end
end})
a.nvim_create_autocmd('VimLeavePre',{callback=function()
    if not disabled then guarded(save) end
end})
vim.keymap.set('n','<leader>ws',function() guarded(save) end)
vim.keymap.set('n','<leader>wr',function()
    if #fn.getbufinfo({bufmodified=1})>0 then return vim.notify('Save changes before restoring') end
    if fn.confirm('Replace current layout?', '&Yes\n&No',2)==1 then guarded(load) end
end)
vim.keymap.set('n','<leader>wd',function()
    if fn.confirm('Delete saved workspace?', '&Yes\n&No',2)==1 then
        disabled=true
        if fn.delete(path)~=0 then vim.notify('No workspace deleted') end
    end
end)
return {save=save,load=load}
