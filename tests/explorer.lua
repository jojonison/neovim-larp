local a,f=vim.api,vim.fn
local tmp=f.tempname()
vim.env.XDG_STATE_HOME=tmp..'/state'
vim.env.XDG_CACHE_HOME=tmp..'/cache'
vim.opt.runtimepath:prepend(f.getcwd())
dofile('init.lua')
vim.cmd("filetype on")
local root=tmp..'/project'
f.mkdir(root..'/src','p')
f.mkdir(root..'/empty','p')
f.writefile({'return 1'},root..'/src/a λ.lua')
f.writefile({},root..'/.hidden')
vim.loop.fs_symlink(root,root..'/link')
vim.cmd.cd(root)
local function keys(s) f.feedkeys(s,'xt') end
local function lines() return table.concat(a.nvim_buf_get_lines(0,0,-1,false),'\n') end
local function at(name) assert(f.getline('.'):find(name,1,true),lines()..' cursor '..f.line('.')) end
vim.cmd('edit '..f.fnameescape('src/a λ.lua'))
local file=a.nvim_get_current_buf()
vim.wait(50)
assert(vim.treesitter.highlighter.active[file])
keys(' E')
at('a λ.lua')
assert(not lines():find('.hidden',1,true))
keys('y')
assert(f.getreg('"')=='src/a λ.lua')
keys('q e')
at('a λ.lua')
keys('h')
at('src')
keys('h.')
assert(lines():find('.hidden',1,true))
keys('l')
assert(lines():find('a λ.lua',1,true))
keys('W')
assert(not lines():find('a λ.lua',1,true))
keys('ggl')
at('empty')
keys(' E')
at('a λ.lua')
keys('v')
assert(a.nvim_get_current_buf()==file and f.winnr('$')==3)
keys(' E')
local input,confirm=f.input,f.confirm
f.input=function() return 'test.txt' end
keys('a')
at('test.txt')
assert(f.filereadable('src/test.txt')==1)
f.input=function() return 'other.txt' end
keys('r')
at('other.txt')
f.confirm=function() return 2 end
keys('d')
assert(f.filereadable('src/other.txt')==1)
f.confirm=function() return 1 end
keys('d')
assert(f.filereadable('src/other.txt')==0)
keys(' E')
vim.bo[file].modified=true
keys('d')
assert(f.filereadable('src/a λ.lua')==1)
vim.bo[file].modified=false
keys('Wgg')
f.delete(root..'/empty','d')
keys('l')
assert(lines():find('[unreadable]',1,true))
keys('R')
assert(not lines():find('[unreadable]',1,true))
f.input,f.confirm=input,confirm
keys('q')
vim.g.nerd_icons=true
f.system({'git','init','-q'})
f.system({'git','add','src'})
f.system({'git','-c','user.name=Test','-c','user.email=test@example.invalid','commit','-qm','fixture'})
f.writefile({'return 2'},'src/a λ.lua')
f.writefile({},'src/new')
keys(' E')
assert(vim.wait(1000,function() return lines():find(' a λ.lua M',1,true) and lines():find('new ?',1,true) end),lines())
keys('q')
vim.cmd.cd('/')
f.delete(tmp,'rf')
print('Explorer passed')
