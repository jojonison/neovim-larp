local M = {}
vim.opt.runtimepath:prepend(vim.fn.stdpath('config')..'/themes')

local curated = {
    {'Tokyo Night · Night', 'tokyonight-night'},
    {'Tokyo Night · Storm', 'tokyonight-storm'},
    {'Tokyo Night · Moon', 'tokyonight-moon'},
    {'Tokyo Night · Day', 'tokyonight-day', 'light'},
    {'Darcula', 'darcula'},
    {'Dracula', 'dracula'},
    {'Catppuccin · Mocha', 'catppuccin-mocha'},
    {'Catppuccin · Macchiato', 'catppuccin-macchiato'},
    {'Catppuccin · Frappé', 'catppuccin-frappe'},
    {'Catppuccin · Latte', 'catppuccin-latte', 'light'},
    {'Gruvbox · Dark', 'gruvbox'},
    {'Gruvbox · Light', 'gruvbox', 'light'},
    {'Nord', 'nord'},
    {'One Dark', 'onedark'},
    {'Rosé Pine · Main', 'rose-pine-main'},
    {'Rosé Pine · Moon', 'rose-pine-moon'},
    {'Rosé Pine · Dawn', 'rose-pine-dawn', 'light'},
}

function M.list(all, background)
    local items, known = {}, {}
    local function add(label, name, bg)
        bg = bg or 'dark'
        known[name] = true
        table.insert(items, {label=label, name=name, bg=bg,
            search=(label..' '..name..' '..bg):lower()})
    end
    for _, row in ipairs(curated) do add(unpack(row)) end
    if all then
        for _, name in ipairs(vim.fn.getcompletion('', 'color')) do
            if not known[name] then add(name,name,background) end
        end
    end
    return items
end

function M.switch(name, bg)
    local pairs_by_family = {
        {'tokyonight-night','tokyonight-day','tokyonight-moon','tokyonight-storm'},
        {'catppuccin-mocha','catppuccin-latte','catppuccin-macchiato','catppuccin-frappe'},
        {'rose-pine-main','rose-pine-dawn','rose-pine-moon'},
    }
    for _, family in ipairs(pairs_by_family) do
        if vim.tbl_contains(family,name) then return family[bg=='light' and 2 or 1] end
    end
    for _, row in ipairs(curated) do
        if row[2]==name and name~='gruvbox' then return nil end
    end
    return name
end
return M
