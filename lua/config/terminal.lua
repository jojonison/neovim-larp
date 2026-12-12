local a,fn = vim.api,vim.fn
local sessions, current, panel, number = {},nil,nil,0
local function visible()
    return panel and a.nvim_win_is_valid(panel) and current and a.nvim_win_get_buf(panel)==current.buf
end
local function header()
    if not visible() then return end
    local parts = {' Terminal '}
    for _,s in ipairs(sessions) do
        local label = s.id..' '..s.name:gsub('%%','%%%%')
        table.insert(parts,(s==current and '%#TabLineSel#' or '%#TabLine#')..' '..label..' %*')
    end
    vim.wo[panel].winbar = table.concat(parts,' ')
end
local function show(s,vertical)
    if not visible() then
        vim.cmd(vertical and 'botright vsplit' or 'botright '..math.max(4,math.floor(vim.o.lines*.3))..'split')
        panel = a.nvim_get_current_win()
    end
    a.nvim_set_current_win(panel)
    if not s then
        number = number+1
        s = {id=number,name='Bash',buf=a.nvim_create_buf(false,true)}
        table.insert(sessions,s)
        a.nvim_win_set_buf(panel,s.buf)
        vim.bo.bufhidden='hide'
        fn.termopen({vim.o.shell},{cwd=fn.getcwd()})
        vim.bo.buflisted=false
        vim.keymap.set('t','<Esc><Esc>',[[<C-\><C-n>]],{buffer=true})
        a.nvim_create_autocmd('TermClose',{buffer=s.buf,once=true,callback=vim.schedule_wrap(function()
            for i,item in ipairs(sessions) do
                if item==s then table.remove(sessions,i); break end
            end
            if current==s then
                local was_visible = visible()
                current=sessions[#sessions]
                if was_visible and current then a.nvim_win_set_buf(panel,current.buf) end
                if was_visible and not current and #a.nvim_list_wins()>1 then a.nvim_win_close(panel,true) end
            end
            header()
        end)})
    else
        a.nvim_win_set_buf(panel,s.buf)
    end
    current=s
    vim.wo.number=false
    vim.wo.relativenumber=false
    header()
    vim.cmd.startinsert()
end
local function map(k,action) vim.keymap.set('n','<leader>t'..k,action) end
map('t',function()
    if visible() then a.nvim_win_hide(panel) else show(current) end
end)
map('n',function() show() end)
map('v',function()
    if visible() then a.nvim_win_hide(panel) end
    show(current,true)
end)
map('l',function()
    vim.ui.select(sessions,{prompt='Terminals',format_item=function(s) return s.id..' '..s.name end},
        function(s) if s then show(s) end end)
end)
map('r',function()
    if current then
        local name=fn.input('Session name: ',current.name)
        if name~='' then current.name=name; header() end
    end
end)
map('x',function()
    if current and fn.confirm('Stop '..current.name..'?', '&Yes\n&No',2)==1 then
        fn.jobstop(vim.b[current.buf].terminal_job_id)
    end
end)
