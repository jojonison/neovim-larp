# Bundled theme revisions
- [tokyonight](https://github.com/folke/tokyonight.nvim/tree/d8e9ca64c0b8e574051f14bf1486ecd12b81de89)
- [catppuccin](https://github.com/catppuccin/nvim/tree/1bf070129c0b6f77cc23f6a2212dcdc868308c52)
- [darcula](https://github.com/doums/darcula/tree/faf8dbab27bee0f27e4f1c3ca7e9695af9b1242b)
- [dracula](https://github.com/dracula/vim/tree/c689958744a93851b870e17ede7e9cbd28bc7cf8)
- [nord](https://github.com/nordtheme/vim/tree/f13f5dfbb784deddbc1d8195f34dfd9ec73e2295)
- [onedark](https://github.com/joshdick/onedark.vim/tree/47bec7a6196a843dad195d2666c3ac84c6e80c78)
- [rose-pine](https://github.com/rose-pine/neovim/tree/ff483051a47e27d84bdef47703538df1ed9f4a47)

Only theme runtime files are bundled. Dracula and Alucard load their shared base outside colors/ to keep it out of completion. Darcula uses MPL 2.0 as specified in its upstream README. Gruvbox is listed in the main README.
Darcula’s single-load guard is removed so repeated previews reapply its highlights.
