local a,fn=vim.api,vim.fn
local M={}
function M.open(apply,save,all)
    local original,bg=vim.g.colors_name,vim.o.background
    local themes=require('config.themes').list(all,bg)
    local initial
    for i,item in ipairs(themes) do
        if item.name==original and item.bg==bg then initial=i; break end
    end
    local width,height=math.min(38,vim.o.columns-4),math.min(12,vim.o.lines-5)
    if width<14 or height<3 then return vim.notify('Not enough room for themes') end
    local buf=a.nvim_create_buf(false,true)
    vim.bo[buf].bufhidden='wipe'
    local win=a.nvim_open_win(buf,true,{relative='editor',style='minimal',border='rounded',
        title=all and ' All themes ' or ' Themes ',width=width,height=height,row=1,col=vim.o.columns-width-3})
    vim.wo[win].wrap=false
    local ns=a.nvim_create_namespace('ThemePreview')
    local query,index,preview,finished='',initial or 1,themes[initial],false
    local function draw(step)
        if finished or not a.nvim_win_is_valid(win) then return end
        local input=a.nvim_buf_get_lines(buf,0,1,false)[1]:lower()
        if input~=query then index=1; query=input end
        local list=vim.tbl_filter(function(s) return s.search:find(query,1,true)~=nil end,themes)
        index=math.max(1,math.min(#list,index+step))
        local name=list[index]
        if name~=preview then
            if name and apply(name.name,name.bg) then preview=name
            else apply(original,bg); preview=nil end
        end
        local lines={}
        local first=math.max(1,index-height+3)
        for i=first,math.min(#list,first+height-3) do
            lines[#lines+1]={{(i==index and ' > ' or '   ')..(list[i]==themes[initial] and '● ' or '  ')..list[i].label,i==index and 'TabLineSel' or 'NormalFloat'}}
        end
        if not preview then lines[#lines+1]={{name and ' Cannot load theme' or ' No matches','WarningMsg'}} end
        lines[#lines+1]={{' Enter Apply   Esc Cancel','Comment'}}
        a.nvim_buf_clear_namespace(buf,ns,0,-1)
        a.nvim_buf_set_extmark(buf,ns,0,0,{virt_lines=lines,virt_text={{' Search','Comment'}}})
    end
    local function close(commit)
        if finished or (commit and not preview) then return end
        finished=true
        vim.cmd.stopinsert()
        if commit then save() else apply(original,bg) end
        if a.nvim_win_is_valid(win) then a.nvim_win_close(win,true) end
    end
    local function map(key,cb) vim.keymap.set({'i','n'},key,cb,{buffer=buf}) end
    for key,step in pairs({['<Up>']=-1,['<C-p>']=-1,['<Down>']=1,['<C-n>']=1}) do
        map(key,function() draw(step) end)
    end
    map('<CR>',function() draw(0); close(true) end)
    map('<Esc>',function() close(false) end)
    map('<C-c>',function() close(false) end)
    a.nvim_create_autocmd({'TextChangedI','TextChanged'},{buffer=buf,callback=function() draw(0) end})
    a.nvim_create_autocmd('BufLeave',{buffer=buf,once=true,callback=function()
        if not finished then vim.schedule(function() close(false) end) end
    end})
    draw(0)
    vim.cmd.startinsert()
end
return M
