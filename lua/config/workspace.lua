local a, fn = vim.api, vim.fn
local dir = fn.stdpath('state')..'/workspaces'
local path = dir..'/'..fn.sha256(fn.getcwd())..'.json'
local disabled = #a.nvim_list_uis()==0
a.nvim_create_autocmd('StdinReadPre',{callback=function() disabled=true end})

local function filename(b)
    local name = a.nvim_buf_get_name(b)
    if vim.bo[b].buftype=='' and vim.bo[b].buflisted and fn.filereadable(name)==1 then return name end
end

-- Prune special windows and collapse redundant split nodes.
local function snapshot(node)
    local kind,id = unpack(node)
    if kind=='leaf' then
        local file = filename(a.nvim_win_get_buf(id))
        if not file then return end
        return {file=file, cursor=a.nvim_win_get_cursor(id), active=id==a.nvim_get_current_win(),
            width=a.nvim_win_get_width(id), height=a.nvim_win_get_height(id)}
    end
    local children = {}
    for _,child in ipairs(id) do children[#children+1]=snapshot(child) end
    if #children<2 then return children[1] end
    return {kind=kind, children=children}
end

local function save()
    require('config.windows').restore()
    local data = {files={},tabs={}}
    for _,b in ipairs(a.nvim_list_bufs()) do
        data.files[#data.files+1]=filename(b)
    end
    if #data.files==0 then return end
    for i=1,fn.tabpagenr('$') do
        data.tabs[#data.tabs+1]=snapshot(fn.winlayout(i))
    end
    if #data.tabs==0 then data.tabs={{file=data.files[1],cursor={1,0},width=vim.o.columns,height=vim.o.lines-3}} end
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
    for _,node in ipairs(data.tabs) do tabs[#tabs+1]=prune(node) end
    if #tabs==0 then return end
    for _,file in ipairs(data.files) do
        if fn.filereadable(file)==1 then vim.bo[fn.bufadd(file)].buflisted=true end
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
    if fn.tabpagenr('$')>1 then vim.cmd('tabonly') end
    if fn.winnr('$')>1 then vim.cmd('only') end
    for i,node in ipairs(tabs) do
        if i>1 then vim.cmd('tabnew') end
        build(node,a.nvim_get_current_win())
    end
    local active=leaves[1].win
    for _,leaf in ipairs(leaves) do
        local w=leaf.win
        a.nvim_win_set_width(w,leaf.width)
        a.nvim_win_set_height(w,leaf.height)
        leaf.cursor[1]=math.min(leaf.cursor[1],a.nvim_buf_line_count(a.nvim_win_get_buf(w)))
        a.nvim_win_set_cursor(w,leaf.cursor)
        if leaf.active then active=w end
    end
    a.nvim_set_current_win(active)
end

local function guarded(action)
    local ok,err=pcall(action)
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
