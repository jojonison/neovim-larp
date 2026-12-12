local a,fn=vim.api,vim.fn
vim.g.netrw_banner=0
vim.g.netrw_liststyle=3
vim.g.netrw_keepdir=1
vim.g.netrw_winsize=-30
local function editor(w)
    if not w or not a.nvim_win_is_valid(w) or fn.win_id2win(w)==0 then return false end
    local b=a.nvim_win_get_buf(w)
    return a.nvim_win_get_config(w).relative=='' and vim.bo[b].buftype=='' and vim.bo[b].filetype~='netrw'
end
local function target()
    if editor(vim.t.last_editor) then return vim.t.last_editor end
    for _,w in ipairs(a.nvim_tabpage_list_wins(0)) do if editor(w) then return w end end
end
local uv,icon=vim.loop,require('config.icons')
local tabs={}
local function join(dir,name) return dir:gsub('/$','')..'/'..name end
local function inside(path,dir) return path~=dir and vim.startswith(path,join(dir,'')) end
local function live(t)
    return t and t.win and a.nvim_win_is_valid(t.win) and a.nvim_win_get_buf(t.win)==t.buf
end
local function selected(t)
    return t.rows[a.nvim_win_get_cursor(t.win)[1]]
end
local function scan(t,path)
    if t.cache[path] then return t.cache[path] end
    local handle=uv.fs_scandir(path)
    if not handle then return nil end
    local items={}
    while true do
        local name,kind=uv.fs_scandir_next(handle)
        if not name then break end
        local file=join(path,name)
        kind=kind or (uv.fs_lstat(file) or {}).type
        items[#items+1]={name=name,path=file,parent=path,dir=kind=='directory',kind=kind,
            hidden=name:sub(1,1)=='.'}
    end
    table.sort(items,function(x,y)
        if x.dir~=y.dir then return x.dir end
        return x.name<y.name
    end)
    t.cache[path]=items
    return items
end

local function render(t,focus)
    if not live(t) then return end
    local old=selected(t)
    focus=focus or (old and old.path) or t.focus
    local lines,marks,rows={},{},{}
    local cursor
    local function append(text,group)
        local i=#lines
        local start=#lines[i]
        lines[i]=lines[i]..text
        if group then marks[#marks+1]={group,i-1,start,#lines[i]} end
    end
    local function walk(path,prefix)
        local items=scan(t,path)
        if not items then
            lines[#lines+1]=prefix..'[unreadable]'
            return
        end
        local visible=vim.tbl_filter(function(x) return t.hidden or not x.hidden end,items)
        for i,x in ipairs(visible) do
            local last=i==#visible
            lines[#lines+1]=''
            rows[#lines]=x
            if x.path==focus then cursor=#lines end
            append(prefix..(last and '└─ ' or '├─ '),'TreeGuide')
            local glyph,color=icon(x.name,x.dir,t.open[x.path])
            append(glyph..' ',color)
            append(fn.strtrans(x.name),x.path==t.active and 'TreeCurrent' or
                x.dir and 'TreeFolder' or x.hidden and 'TreeGuide' or nil)
            if x.kind=='link' then append(' ↗','TreeAqua') end
            local status=t.git[x.path]
            if status then append(' '..status,({D='TreeRed',M='TreeGold'})[status] or 'TreeGreen') end
            if x.dir and t.open[x.path] then walk(x.path,prefix..(last and '   ' or '│  ')) end
        end
    end
    walk(t.root,'')
    if #lines==0 then lines[1]='  [empty]' end
    t.rows=rows
    vim.bo[t.buf].modifiable=true
    a.nvim_buf_set_lines(t.buf,0,-1,false,lines)
    a.nvim_buf_clear_namespace(t.buf,t.ns,0,-1)
    for _,m in ipairs(marks) do a.nvim_buf_add_highlight(t.buf,t.ns,unpack(m)) end
    vim.bo[t.buf].modifiable=false
    a.nvim_win_set_cursor(t.win,{cursor or math.min(#lines,a.nvim_win_get_cursor(t.win)[1]),0})
end

local function refresh(t,focus)
    t.cache={}
    render(t,focus)
    if fn.executable('git')==0 then return end
    local token={}
    t.request=token
    fn.jobstart({'git','--no-optional-locks','status','--porcelain=v1','-z','--no-renames','-uall','--','.'},{
        cwd=t.root,stdout_buffered=true,on_stdout=function(_,data)
            if t.request~=token or not live(t) then return end
            t.git={}
            -- Porcelain paths start at the repository root, even in a subdirectory.
            local marker=vim.fs.find('.git',{path=t.root,upward=true})[1]
            local root=marker and vim.fs.dirname(marker) or t.root
            -- jobstart represents NUL as newline and splits on actual newlines.
            local raw=table.concat(vim.tbl_map(function(line)
                return (line:gsub('\n','\0'))
            end,data),'\n')
            for entry in raw:gmatch('[^%z]+') do
                local code,path=entry:sub(1,2),join(root,entry:sub(4))
                local status=code:find('D') and 'D' or code:find('A') and '+' or code=='??' and '?' or 'M'
                while inside(path,t.root) do
                    t.git[path]=t.git[path] and t.git[path]~=status and 'M' or status
                    path=vim.fs.dirname(path)
                end
            end
            render(t)
        end})
end

local function change(t,key,x)
    if not x and key~='a' then return end
    local dir=x and (key=='a' and x.dir and x.path or x.parent) or t.root
    local parent=dir
    while inside(parent,t.root) do
        if (uv.fs_lstat(parent) or {}).type~='directory' then return vim.notify('Directory changed, refresh first') end
        parent=vim.fs.dirname(parent)
    end
    local dest,folder
    if key~='d' then
        local name=fn.input(key=='a' and 'Create (end with / for folder): ' or 'Rename: ',key=='r' and x.name or '')
        if name=='' then return end
        folder=key=='a' and name:sub(-1)=='/'
        if folder then name=name:sub(1,-2) end
        if name=='' or name=='.' or name=='..' or name:find('/') then return vim.notify('Use a single filename') end
        dest=join(dir,name)
        if uv.fs_lstat(dest) then return vim.notify('Already exists') end
        if name:sub(1,1)=='.' then t.hidden=true end
    end
    local affected={}
    for _,b in ipairs(a.nvim_list_bufs()) do
        local path=a.nvim_buf_get_name(b)
        if dest and (path==dest or inside(path,dest)) then return vim.notify('Destination buffer exists') end
        if key~='a' and (path==x.path or inside(path,x.path)) then
            if vim.bo[b].modified then return vim.notify('Save your changes first') end
            affected[b]=path
        end
    end
    local ok,err
    if key=='a' then
        if folder then ok,err=uv.fs_mkdir(dest,493)
        else
            ok,err=uv.fs_open(dest,'wx',420)
            if ok then uv.fs_close(ok) end
        end
        t.open[dir]=true
    elseif key=='r' then
        ok,err=uv.fs_rename(x.path,dest)
        if ok then
            for b,path in pairs(affected) do a.nvim_buf_set_name(b,dest..path:sub(#x.path+1)) end
        end
    else
        if fn.confirm('Delete '..x.path..(x.dir and ' and all contents?' or '?'),'&Yes\n&No',2)~=1 then return end
        ok=fn.delete(x.path,x.dir and 'rf' or '')==0
        if ok then
            for b in pairs(affected) do a.nvim_buf_delete(b,{}) end
        end
    end
    if not ok then vim.notify(err or 'Operation failed') end
    local w=target()
    if w then t.active=a.nvim_buf_get_name(a.nvim_win_get_buf(w)) end
    refresh(t,dest)
end

local function close(t)
    if fn.winnr('$')==1 then vim.cmd.enew()
    else a.nvim_win_close(t.win,false) end
end
local function mappings(t)
    local function map(keys,action)
        for _,key in ipairs(keys) do
            vim.keymap.set('n',key,function() action(selected(t),key) end,{buffer=t.buf})
        end
    end
    map({'<CR>','l','o','v','s'},function(x,key)
        if not x then return end
        if x.dir then
            t.cache[x.path]=nil
            t.open[x.path]=not t.open[x.path]
            return render(t)
        end
        if (uv.fs_stat(x.path) or {}).type~='file' then return vim.notify('Not a readable file') end
        local w=target()
        if w then a.nvim_set_current_win(w) else vim.cmd('rightbelow vnew') end
        local cmd=({v='vsplit',s='split'})[key] or 'edit'
        vim.cmd(cmd..' '..fn.fnameescape(x.path))
    end)
    map({'h'},function(x)
        if not x then return end
        if t.open[x.path] then t.open[x.path]=nil; render(t)
        else render(t,x.parent) end
    end)
    map({'a','r','d'},function(x,key) change(t,key,x) end)
    map({'y','Y'},function(x,key)
        if not x then return end
        local path=key=='Y' and x.path or x.path:sub(#join(t.root,'')+1)
        fn.setreg('"',path)
        if #a.nvim_list_uis()>0 and fn.has('clipboard')==1 then fn.setreg('+',path) end
    end)
    map({'.'},function() t.hidden=not t.hidden; render(t) end)
    map({'W'},function() t.open={}; render(t) end)
    map({'R'},function() refresh(t) end)
    map({'q'},function() close(t) end)
    map({'?'},function()
        vim.notify('Enter/l/o open or toggle · h collapse/parent · v/s split\na create · r rename · d delete · y/Y copy relative/absolute path\n. hidden · R refresh · W collapse all · / search · q close')
    end)
end

local function show(reveal)
    local tab=a.nvim_get_current_tabpage()
    local t=tabs[tab]
    if live(t) and not reveal then return close(t) end
    local w=target()
    local path=w and a.nvim_buf_get_name(a.nvim_win_get_buf(w)) or ''
    local root=fn.getcwd()
    if reveal and path~='' and not inside(path,root) then root=vim.fs.dirname(path) end
    if not t or t.root~=root then
        if live(t) then close(t) end
        t={root=root,rows={},open={},git={},ns=a.nvim_create_namespace('ProjectTree')}
        tabs[tab]=t
    end
    t.active=path
    if live(t) then a.nvim_set_current_win(t.win)
    else
        if vim.o.columns<24 then return vim.notify('Not enough room for explorer') end
        vim.cmd('topleft '..math.min(32,math.floor(vim.o.columns*.4))..'vnew')
        t.rows={}
        t.win,t.buf=a.nvim_get_current_win(),a.nvim_get_current_buf()
        vim.t.explorer,vim.t.last_editor=t.win,w
        vim.bo.buftype='nofile'
        vim.bo.buflisted=false
        vim.bo.bufhidden='wipe'
        vim.bo.swapfile=false
        vim.bo.filetype='projecttree'
        vim.wo.number=false
        vim.wo.relativenumber=false
        vim.wo.wrap=false
        vim.wo.signcolumn='no'
        vim.wo.cursorline=true
        vim.wo.winhighlight='CursorLine:TreeCursor'
        vim.wo.winfixwidth=true
        vim.wo.winbar=' %#TreeFolder#'..icon('',true,true)..' '..fn.strtrans(fn.fnamemodify(root,':t')):gsub('%%','%%%%')..'%*%=%#TreeGuide# ? %*'
        mappings(t)
        a.nvim_create_autocmd('BufWinLeave',{buffer=t.buf,callback=function()
            if not live(t) then return end
            local x=selected(t)
            t.focus=x and x.path
            local opts=vim.wo[t.win]
            opts.winbar=''
            opts.winfixwidth=false
            opts.winhighlight=''
            vim.t.explorer=nil
        end})
    end
    if reveal and path~='' then
        if path:sub(#root+1):find('/%.') or fn.fnamemodify(path,':t'):find('^%.') then t.hidden=true end
        local dir=vim.fs.dirname(path)
        while inside(dir,root) do t.open[dir]=true; dir=vim.fs.dirname(dir) end
    end
    refresh(t,reveal and path or t.focus)
end
a.nvim_create_autocmd({'WinEnter','BufEnter','BufWritePost','BufFilePost'}, {callback=function(e)
    local w=a.nvim_get_current_win()
    local t=tabs[a.nvim_get_current_tabpage()]
    if not editor(w) or w==vim.t.explorer then return end
    vim.t.last_editor=w
    if live(t) then
        t.active=a.nvim_buf_get_name(a.nvim_win_get_buf(w))
        if e.event=='BufWritePost' then refresh(t) else render(t) end
    end
end})
a.nvim_create_autocmd('TabClosed',{callback=function()
    vim.schedule(function()
        for id in pairs(tabs) do if not a.nvim_tabpage_is_valid(id) then tabs[id]=nil end end
    end)
end})
vim.keymap.set('n','<leader>e',function() show(false) end)
vim.keymap.set('n','<leader>E',function() show(true) end)
return {target=target}
