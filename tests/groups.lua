local a,f=vim.api,vim.fn
local tmp=f.tempname()
vim.env.XDG_STATE_HOME=tmp
vim.opt.runtimepath:prepend(f.getcwd())
dofile('init.lua')
vim.opt.undofile=false
vim.opt.swapfile=false
local g=require('config.groups')
local ws=require('config.workspace')
local function keys(k) f.feedkeys(a.nvim_replace_termcodes(k,true,false,true),'xt') end
vim.cmd.edit('README.md')
local one=a.nvim_get_current_buf()
vim.cmd.edit('init.lua')
local two=a.nvim_get_current_buf()
assert(#g.files()==2)
keys('<M-J>')
assert(f.tabpagenr()==2 and #g.files()==1 and g.files()[1]==two)
vim.t.label='Code'
vim.cmd.edit('README.md')
assert(g.shared(one))
keys(' bd')
assert(a.nvim_buf_is_valid(one) and #g.files()==1)
keys('<M-k>')
assert(g.files()[1]==one and #g.files()==1)
vim.cmd.vsplit('init.lua')
ws.save()
ws.load()
assert(f.tabpagenr()==1 and f.winnr('$')==2 and #g.files()==2)
keys('<M-j>')
assert(vim.t.label=='Code' and #g.files()==1)
keys(' wn')
assert(f.tabpagenr()==3 and #g.files()==0)
keys('<M-k>')
vim.wait(50)
assert(f.tabpagenr('$')==2)
local path=f.stdpath('state')..'/workspaces/'..f.sha256(f.getcwd())..'.json'
assert(path:sub(1,#tmp)==tmp)
local legacy={files={'README.md','init.lua'},tabs={
    {file='README.md',cursor={1,0},width=80,height=20,active=true}
}}
f.writefile({vim.json.encode(legacy)},path)
ws.load()
assert(f.tabpagenr('$')==1 and #g.files()==2 and a.nvim_get_current_buf()==one)
keys(' wn')
vim.t.label='Pinned'
ws.save()
ws.load()
assert(vim.t.label=='Pinned' and #g.files()==0)
f.delete(tmp,'rf')
print('Groups passed')
