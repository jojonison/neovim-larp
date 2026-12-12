local clangd = {
    name = 'clangd',
    markers = { 'compile_commands.json', 'compile_flags.txt', '.clangd', 'build/compile_commands.json', '.git' },
}
local servers = {
    c = clangd,
    cpp = clangd,
    rust = { name = 'rust-analyzer', markers = { 'Cargo.toml', 'rust-project.json', '.git' } },
    zig = { name = 'zls', markers = { 'build.zig', 'build.zig.zon', '.git' } },
    lua = { name = 'lua-language-server', markers = { '.luarc.json', '.luarc.jsonc', '.git' } },
}
local group = vim.api.nvim_create_augroup('LocalLanguageServers', { clear = true })

vim.api.nvim_create_autocmd('LspAttach', {
    group = group,
    callback = function(event)
        local client = vim.lsp.get_client_by_id(event.data.client_id)
        if not client then return end
        local function bind(method,key,action,desc)
            if client.supports_method('textDocument/'..method) then
                vim.keymap.set('n',key,action,{buffer=event.buf,desc=desc})
            end
        end
        bind('references','gr',vim.lsp.buf.references,'References')
        bind('rename','<leader>rn',vim.lsp.buf.rename,'Rename symbol')
        bind('codeAction','<leader>ca',vim.lsp.buf.code_action,'Code actions')
        bind('formatting','<leader>cf',function() vim.lsp.buf.format({async=true}) end,'Format file')
        if client.server_capabilities.completionProvider then
            vim.bo[event.buf].omnifunc = 'v:lua.vim.lsp.omnifunc'
        end
        vim.keymap.set('n', 'gd', vim.lsp.buf.definition, { buffer = event.buf, desc = 'Go to definition' })
        vim.keymap.set('n', 'K', vim.lsp.buf.hover, { buffer = event.buf, desc = 'Hover documentation' })
    end,
})

vim.api.nvim_create_autocmd('FileType', {
    group = group,
    pattern = vim.tbl_keys(servers),
    callback = function(event)
        local server = servers[event.match]
        local filename = vim.api.nvim_buf_get_name(event.buf)
        if filename == '' or vim.bo[event.buf].buftype ~= '' or vim.fn.executable(server.name) ~= 1 then
            return
        end

        local directory = vim.fs.dirname(filename)
        local nvim_config = vim.fn.stdpath('config')
        local marker = vim.fs.find(server.markers, { path = directory, upward = true })[1]
        local root = directory
        if marker then
            root = vim.fs.dirname(marker)
            if vim.endswith(marker, '/build/compile_commands.json') then
                root = vim.fs.dirname(root)
            end
        end
        local config = { name = server.name, cmd = { server.name }, root_dir = root }

        if event.match == 'lua' then
            local cache = vim.fn.stdpath('cache') .. '/lua-language-server'
            vim.list_extend(config.cmd, { '--logpath=' .. cache .. '/log', '--metapath=' .. cache .. '/meta' })
        end

        if event.match == 'lua' and vim.startswith(filename, nvim_config .. '/') then
            config.root_dir = nvim_config
            config.settings = {
                Lua = {
                    runtime = { version = 'LuaJIT' },
                    diagnostics = { globals = { 'vim' } },
                },
            }
        end

        vim.lsp.start(config, { bufnr = event.buf })
    end,
})
