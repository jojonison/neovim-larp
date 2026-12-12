local a,f=vim.api,vim.fn
local ns=a.nvim_create_namespace('JellyCursor')
local enabled,last,frame,serial=true,nil,nil,0
local function reset()
    serial=serial+1
    if frame then vim.schedule(function() vim.cmd("redraw!") end) end
    last,frame=nil,nil
end

-- Draw only during redraw of the moving window, even for shared buffers.
a.nvim_set_decoration_provider(ns,{
    on_win=function(_,win,buf)
        if not frame or frame.win~=win then return false end
        for _,cell in ipairs(frame.cells) do
            a.nvim_buf_set_extmark(buf,ns,cell.line-1,0,{
                ephemeral=true,virt_text={{cell.glyph,'CursorLineNr'}},
                virt_text_win_col=cell.col,hl_mode='combine',
            })
        end
        return false
    end,
})
local function move()
    if not enabled or #a.nvim_list_uis()==0 or vim.bo.buftype~='' or
        a.nvim_win_get_config(0).relative~='' or f.mode()~='n' then return reset() end
    local win=a.nvim_get_current_win()
    local info=f.getwininfo(win)[1]
    local pos={win=win,x=f.wincol(),y=f.winline(),top=info.topline,left=f.winsaveview().leftcol}
    local old=last
    reset()
    last=pos
    if not old or old.win~=win or old.top~=pos.top or old.left~=pos.left then return end
    local dx,dy=pos.x-old.x,pos.y-old.y
    local distance=math.max(math.abs(dx),math.abs(dy))
    if distance==0 then return end
    local token=serial
    local rows={}
    local line=info.topline
    while line<=info.botline do
        local row=f.screenpos(win,line,1).row-info.winrow+1
        if row>0 then rows[row]=line end
        line=math.max(line,f.foldclosedend(line))+1
    end
    local function tick(i)
        if token~=serial then return end
        if i>=10 or a.nvim_get_current_win()~=win or f.mode()~='n' then
            frame=nil
            vim.cmd('redraw!')
            return
        end
        local cells={}
        local length=math.ceil(math.min(distance,6)*(1-i/10)^2)
        for j=1,length do
            local offset=i>=6 and i<=7 and -1 or j
            local x=pos.x-math.floor(dx*offset/distance+.5)
            local y=pos.y-math.floor(dy*offset/distance+.5)
            if rows[y] and x>info.textoff and x<=info.width then
                local shade=math.min(4,1+math.floor(i/3)+(j-1))
                local edge=math.abs(dx)>math.abs(dy) and (dx>0 and '▐' or '▌') or (dy>0 and '▄' or '▀')
                table.insert(cells,{line=rows[y],col=x-1,glyph=({edge,'▓','▒','░'})[shade]})
            end
        end
        frame={win=win,cells=cells}
        vim.cmd('redraw!')
        vim.defer_fn(function() tick(i+1) end,16)
    end
    tick(0)
end
a.nvim_create_autocmd('CursorMoved',{callback=move})
a.nvim_create_autocmd({'WinLeave','BufLeave','InsertEnter','CmdlineEnter','WinScrolled','VimResized'},{callback=reset})
vim.keymap.set('n','<leader>uj',function()
    enabled=not enabled
    reset()
    vim.cmd('redraw!')
    vim.notify('Jelly cursor '..(enabled and 'on' or 'off'))
end)
