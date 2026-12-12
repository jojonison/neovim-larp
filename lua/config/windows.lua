local fn = vim.fn
local saved
local function restore()
    if saved and vim.deep_equal(saved.layout, fn.winlayout()) then
        vim.cmd(saved.cmd)
    end
    saved = nil
end
for key, cmd in pairs({Left='vertical resize -5', Right='vertical resize +5',
    Up='resize +3', Down='resize -3', se='wincmd ='}) do
    local suffix = key == 'se' and key or '<'..key..'>'
    local function resize()
        saved = nil
        if vim.api.nvim_win_get_config(0).relative == '' then vim.cmd(cmd) end
    end
    vim.keymap.set('n','<leader>'..suffix,resize)
    if key ~= 'se' then
        vim.keymap.set({'n','t'},'<M-'..key..'>',resize)
    end
end
vim.keymap.set('n','<leader>sm',function()
    if saved then return restore() end
    if fn.winnr('$') < 2 then return end
    saved = {layout=fn.winlayout(), cmd=fn.winrestcmd()}
    vim.cmd('wincmd |')
    vim.cmd('wincmd _')
end)
vim.api.nvim_create_autocmd({'WinNew','WinClosed','TabLeave'}, {callback=function() saved=nil end})
return {restore=restore}
