local a,fn=vim.api,vim.fn
local enabled=true
local states={}
local branches={}
local group='IslandGit'
for name,spec in pairs({Add={'+','#b8bb26'},Change={'~','#fabd2f'},Delete={'_','#fb4934'}}) do
    a.nvim_set_hl(0,group..name,{fg=spec[2]})
    fn.sign_define(group..name,{text=spec[1],texthl=group..name})
end

local function render(b,state)
    fn.sign_unplace(group,{buffer=b})
    state.hunks={}
    if not enabled or not state.base then return end
    local lines=a.nvim_buf_get_lines(b,0,-1,false)
    local text=table.concat(lines,'\n')..(vim.bo[b].endofline and '\n' or '')
    if #lines==1 and lines[1]=='' then text='' end
    for _,h in ipairs(vim.diff(state.base,text,{result_type='indices'})) do
        local _,old,start,count=unpack(h)
        start=math.max(1,start)
        table.insert(state.hunks,start)
        for i=0,math.max(1,count)-1 do
            local kind=count==0 and 'Delete' or i<old and 'Change' or 'Add'
            fn.sign_place(0,group,group..kind,b,{lnum=start+i,priority=5})
        end
    end
end

local function refresh(b)
    local path=a.nvim_buf_get_name(b)
    if vim.bo[b].buftype~='' or path=='' or fn.executable('git')==0 then return end
    local dir=fn.fnamemodify(path,':h')
    if fn.isdirectory(dir)==0 then return end
    local state={hunks={}}
    states[b]=state
    vim.b[b].branch=branches[dir]
    render(b,state)
    local function git(args,done)
        local output={}
        fn.jobstart(vim.list_extend({'git','-C',dir},args),{
            stdout_buffered=true,
            on_stdout=function(_,lines) output=lines end,
            on_exit=vim.schedule_wrap(function(_,code)
                if states[b]==state and a.nvim_buf_is_loaded(b) then done(code,output) end
            end)
        })
    end
    local function branch(code,lines)
        branches[dir]=code==0 and lines[1] or nil
        vim.b[b].branch=branches[dir]
        vim.cmd.redrawstatus()
    end
    git({'symbolic-ref','--short','HEAD'},function(code,lines)
        if code==0 then branch(code,lines)
        elseif code==1 then git({'rev-parse','--short','HEAD'},branch)
        else branch(code,lines) end
    end)
    if not enabled or fn.getfsize(path)>2097152 then return end
    git({'show',':./'..fn.fnamemodify(path,':t')},function(code,lines)
        if code~=0 then return end
        for _,line in ipairs(lines) do if line:find('\n',1,true) then return end end
        state.base=table.concat(lines,'\n'):gsub('\r\n','\n')
        render(b,state)
    end)
end

-- Entering a new file emits both window and buffer events.
local pending={}
a.nvim_create_autocmd({'BufWinEnter','BufEnter','BufWritePost','BufFilePost'}, {callback=function(e)
    local b=e.buf
    if pending[b] then return end
    pending[b]=true
    vim.schedule(function()
        pending[b]=nil
        if a.nvim_buf_is_loaded(b) then refresh(b) end
    end)
end})
a.nvim_create_autocmd('BufUnload',{callback=function(e) states[e.buf]=nil end})
a.nvim_create_autocmd({'TextChanged','TextChangedI'}, {callback=function(e)
    local state=states[e.buf]
    if not enabled or not state or not state.base then return end
    local tick=a.nvim_buf_get_changedtick(e.buf)
    vim.defer_fn(function()
        if states[e.buf]==state and tick==a.nvim_buf_get_changedtick(e.buf) then render(e.buf,state) end
    end,180)
end})
local function refresh_visible()
    for _,info in ipairs(fn.getbufinfo({bufloaded=1})) do
        if #info.windows>0 then refresh(info.bufnr) end
    end
end
a.nvim_create_autocmd('FocusGained',{callback=refresh_visible})
vim.keymap.set('n','<leader>ug',function()
    enabled=not enabled
    if not enabled then fn.sign_unplace(group) end
    refresh_visible()
end)
for key,step in pairs({[']c']=1,['[c']=-1}) do
    vim.keymap.set('n',key,function()
        if vim.wo.diff then return vim.cmd('normal! '..key) end
        local state=states[a.nvim_get_current_buf()]
        if not state or not enabled then return end
        for i=1,#state.hunks do
            local line=state.hunks[step==1 and i or #state.hunks-i+1]
            if (line-fn.line('.'))*step>0 then return fn.cursor(line,1) end
        end
    end)
end
