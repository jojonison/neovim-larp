local a,ts=vim.api,vim.treesitter
local M={}
function M.highlights()
    for name,style in pairs({Comment='italic',Keyword='bold'}) do
        local hl=a.nvim_get_hl(0,{name=name,link=false})
        hl[style]=true
        a.nvim_set_hl(0,name,hl)
    end
    a.nvim_set_hl(0,'SyntaxParameter',{italic=true,fg=a.nvim_get_hl(0,{name='Normal',link=false}).fg})
    if vim.g.colors_name=='gruvbox' and vim.o.background=='dark' then
        for group,c in pairs({['function']=0xfabd2f,['function.call']=0xfabd2f,
            ['function.builtin']=0x8ec07c,field=0x83a598,property=0x83a598,
            operator=0xfe8019,['string.escape']=0xfe8019,['comment.documentation']=0x8ec07c,
            ['punctuation.bracket']=0xa89984,['punctuation.delimiter']=0xa89984,
            constructor=0xfabd2f,type=0xfabd2f,keyword=0xfb4934}) do
            a.nvim_set_hl(0,'@'..group,{fg=c,bold=group=='keyword'})
        end
        a.nvim_set_hl(0,'@parameter',{link='SyntaxParameter'})
    end
    for capture,target in pairs({keyword='Keyword',['function']='Function',string='String',
        number='Number',type='Type',comment='Comment',constant='Constant',
        parameter='SyntaxParameter',operator='Operator',field='Identifier',property='Identifier',
        ['function.call']='Function',['function.builtin']='Special',method='Function',
        ['method.call']='Function',constructor='Type',['type.builtin']='Type',
        ['type.definition']='Typedef',boolean='Boolean',float='Float',
        ['comment.documentation']='SpecialComment',['string.escape']='SpecialChar',
        ['punctuation.bracket']='Delimiter',['punctuation.delimiter']='Delimiter',
        ['punctuation.special']='Special',conditional='Conditional',['repeat']='Repeat',
        ['keyword.return']='Keyword',['keyword.function']='Keyword'}) do
        a.nvim_set_hl(0,'@'..capture,{default=true,link=target})
    end
end
local function start(b)
    local ft=vim.bo[b].filetype
    if vim.b[b].syntax_legacy or ft=='netrw' or (vim.bo[b].buftype~='' and ft~='help')
        or vim.fn.getfsize(a.nvim_buf_get_name(b))>2097152 then return false end
    local lang=ts.language.get_lang(ft) or ft
    local ok=pcall(function()
        assert(ts.query.get(lang,'highlights'))
        ts.start(b,lang)
    end)
    return ok
end
a.nvim_create_autocmd('FileType',{callback=function(e)
    local b=e.buf
    vim.schedule(function()
        if a.nvim_buf_is_loaded(b) then start(b) end
    end)
end})
vim.keymap.set('n','<leader>us',function()
    local b=a.nvim_get_current_buf()
    if ts.highlighter.active[b] then
        ts.stop(b)
        vim.b.syntax_legacy=true
        vim.bo.syntax=vim.bo.filetype
        vim.notify('Built-in syntax')
    else
        vim.b.syntax_legacy=false
        vim.notify(start(b) and 'Tree-sitter' or 'Using built-in syntax')
    end
end)
vim.keymap.set('n','<leader>ui',function() vim.show_pos() end)
return M
