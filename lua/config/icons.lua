local types = {
    lua={'','Blue'}, py={'','Gold'}, ts={'','Blue'}, js={'','Gold'},
    vue={'','Green'}, zig={'','Orange'}, md={'󰂺','Aqua'}, json={'','Gold'},
    ['.gitignore']={'','Red'}, ['.gitconfig']={'','Red'}, vim={'','Green'},
    c={'','Blue'}, sh={'','Green'}, html={'','Orange'}, css={'','Blue'},
}
return function(name,dir,expanded)
    local nerd=vim.g.nerd_icons==true or vim.env.NVIM_NERD_ICONS=='1'
    if dir then
        local arrow=expanded and '▾' or '▸'
        return arrow..(nerd and (expanded and ' 󰉖' or ' 󰉋') or ''),'TreeGold'
    end
    local spec=types[name] or types[name:match('%.([^%.]+)$')]
    return nerd and (spec and spec[1] or '󰈔') or (spec and '◆' or '·'),
        spec and 'Tree'..spec[2] or 'Normal'
end
