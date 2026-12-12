local a,fn = vim.api,vim.fn
local buffers = require('config.buffers')
local function map(key,action) vim.keymap.set('n','<leader>'..key,action) end
local function pick(source, fallback)
    if fn.executable('fzf')==0 or not source then return fallback() end
    local input,output = fn.tempname(),fn.tempname()
    if type(source)=='table' then
        fn.writefile(source,input)
        source = 'cat '..fn.shellescape(input)
    end
    local width,height = math.floor(vim.o.columns*.88),math.floor(vim.o.lines*.72)
    local buf = a.nvim_create_buf(false,true)
    local win = a.nvim_open_win(buf,true,{relative='editor',style='minimal',border='rounded',
        width=width,height=height,row=2,col=math.floor((vim.o.columns-width)/2)})
    local cmd = source.." | fzf --multi --layout=reverse --expect=ctrl-v,ctrl-x --preview='head -200 -- {}' > "..fn.shellescape(output)
    fn.termopen(cmd,{on_exit=vim.schedule_wrap(function(_,code)
        local lines = code==0 and fn.filereadable(output)==1 and fn.readfile(output) or {}
        fn.delete(input)
        fn.delete(output)
        if a.nvim_win_is_valid(win) then a.nvim_win_close(win,true) end
        if a.nvim_buf_is_valid(buf) then a.nvim_buf_delete(buf,{force=true}) end
        local split = ({['ctrl-v']='vsplit',['ctrl-x']='split'})[table.remove(lines,1)]
        for i,path in ipairs(lines) do
            local b = fn.bufadd(path)
            vim.bo[b].buflisted = true
            require("config.groups").add(b)
            if split then
                local ok = pcall(vim.cmd,split)
                if not ok then split=nil end
            end
            if split or i==1 then buffers.select(b) end
        end
    end)})
    vim.cmd.startinsert()
end
map('ff',function()
    pick(fn.executable('rg')==1 and "rg --files --hidden -g '!.git' -g '!.nvimlog'" or nil,
        function() fn.feedkeys(':find ','n') end)
end)
map('fr',function()
    pick(vim.tbl_filter(function(p) return fn.filereadable(p)==1 end,vim.v.oldfiles),function() vim.cmd('browse oldfiles') end)
end)
map('fb',function()
    vim.ui.select(buffers.files(),{prompt='Open files',format_item=function(b)
        return fn.fnamemodify(a.nvim_buf_get_name(b),':~:.')
    end},buffers.select)
end)
local running
local function grep(query)
    if query=='' then return end
    if fn.executable('rg')==0 then
        pcall(vim.cmd,'vimgrep /'..fn.escape(query,'/')..'/gj **/*')
    else
        if running then pcall(fn.jobstop,running) end
        local results,errors={},{}
        running=fn.jobstart({'rg','--vimgrep','--hidden','-g','!.git','-g','!.nvimlog','--',query,'.'},{
            stdout_buffered=true,stderr_buffered=true,
            on_stdout=function(_,lines) results=lines end,
            on_stderr=function(_,lines) errors=lines end,
            on_exit=vim.schedule_wrap(function(id,code)
                if running~=id then return end
                running=nil
                vim.g.searching=false
                vim.cmd.redrawstatus()
                if code>1 then return vim.notify(table.concat(errors,'\n'),vim.log.levels.WARN) end
                if results[#results]=='' then table.remove(results) end
                fn.setqflist({},'r',{lines=results,efm='%f:%l:%c:%m',title=query})
                if code==0 then vim.cmd.copen() else vim.notify('No matches') end
            end)
        })
        vim.g.searching=running>0
        vim.cmd.redrawstatus()
        if running<=0 then vim.notify('Cannot start ripgrep') end
        return
    end
    if #fn.getqflist()>0 then vim.cmd.copen() else vim.notify('No matches') end
end
map('fg',function() grep(fn.input('Search: ')) end)
map('/',function() grep(fn.expand('<cword>')) end)
