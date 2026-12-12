local f=vim.fn
local child=f.jobstart({vim.v.progpath,'--embed','-u','NONE','-i','NONE'},{rpc=true})
local function call(method,...)
    return vim.rpcrequest(child,'nvim_'..method,...)
end
call('ui_attach',100,30,{rgb=true})
call('command','set noswapfile shortmess+=I')
call('exec_lua',[[
    vim.opt.runtimepath:prepend(vim.fn.getcwd())
    vim.g.mapleader=' '
    vim.api.nvim_buf_set_lines(0,0,-1,false,{'abcdefghijk','abcdefghijk','abcdefghijk'})
    require('config.jelly')
]],{})
local function key(k,col)
    call('input',k)
    assert(vim.wait(500,function() return call('eval',"col('.')")==col end))
end
key('l',2)
vim.wait(25)
key('5l',7)
local function cell() return call('eval','screenstring(1,6)') end
assert(vim.wait(100,function() return cell()~='f' end,5),cell())
vim.wait(230)
assert(cell()=='f')
key(' uj5h',2)
vim.wait(30)
assert(call('eval','screenstring(1,3)')=='c')
assert(call('eval','v:errmsg')=='')
f.jobstop(child)
print('Jelly passed')
