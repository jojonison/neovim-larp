# Neovim on Linux Mint

Open files with `nvim path/to/file`. This config uses Mint's Neovim 0.9.5 and
its bundled runtime. It starts offline, with or without language servers.

## Gruvbox workspace

From your project directory, run `gnome-terminal --profile=Gruvbox -- nvim`
or open the Gruvbox profile and run `nvim file1 file2`. The default terminal
profile stays unchanged. Use Space ut to toggle the editor background.
The profile controls actual transparency (15%).

| Normal mode | Action |
|---|---|
| Space ff / fr / fb | Find files / recent files / open buffers |
| Space fg / Space / | Search a regex / word under cursor in quickfix |
| Space e / cd | Toggle explorer / browse current file’s directory |
| H / L / Space bb | Previous / next / alternate buffer |
| Space 1–9 | Select numbered file, or click its label |
| Space bd / bo | Close file / other saved files |
| Space sv / sh / se / sx | Vertical split / horizontal split / equalize / close |
| Ctrl+h/j/k/l | Focus left/down/up/right |
| Space tt / tn | Toggle shell panel / create another shell |
| Space tl / tv | Select session / move active shell to a vertical split |
| Space tr / tx | Rename / confirm stopping active session |

With two or more file panes, each pane shows a filename island. Gold marks
the focused pane, `•` marks unsaved changes, and `RO` means read-only.
The global file bar stays clickable. Returning to one file pane hides its island.

In the file or recent picker, type to filter, Tab or Shift+Tab to mark
files, Enter to open, Ctrl+v or Ctrl+x for vertical or horizontal splits,
and Esc to cancel. Search includes hidden files and respects ripgrep ignore
rules. Use :cnext, :cprevious and :cclose for search results.

In a shell press Esc twice to return to normal mode, then use the shortcuts
above. Press i to resume typing. Hidden shells run until exit or Neovim closes.
Use :write before closing modified files.

### Project tree

Press Space e to toggle the left sidebar or Space E to reveal the current file.
Each tab remembers expanded folders. The root follows the working directory
when opened. Revealing a file outside it uses that file’s parent directory.
Space cd still opens netrw.

| In the tree | Action |
|---|---|
| Enter / l / o | Open file or toggle folder |
| h / W | Collapse or move to parent / collapse all |
| v / s | Open in vertical / horizontal split |
| . / R | Toggle dotfiles / refresh filesystem and Git status |
| a | Create beside a file or inside a folder. End the name with / for a directory |
| r / d | Rename / permanently delete after confirmation, including directory contents |
| y / Y | Copy relative / absolute path |
| / / ? / q | Search visible rows / help / close |

Git marks changed files with `M`, staged additions with `+` and untracked
files with `?`. Deleted files appear as `D` on their remaining parent folders.
Mixed folder changes show `M`. Symlinks have an arrow and the tree skips
directory symlinks to avoid cycles.

### Icons and highlighting

Standard fonts use Unicode symbols. For file-type glyphs, unpack the
[JetBrainsMono Nerd Font](https://www.nerdfonts.com/font-downloads)
Mono TTF files into `~/.local/share/fonts/` and run `fc-cache -f`.
New Gruvbox profiles pick up JetBrainsMono Nerd Font Mono automatically.
For an existing profile select that font in GNOME Terminal Preferences.
Launch with `NVIM_NERD_ICONS=1 nvim` or set `vim.g.nerd_icons = true` at
the top of init.lua. Remove the opt-in to restore Unicode symbols.

Tree-sitter uses the bundled C, Lua, Query, Vimscript and Vim help parsers.
Space us switches between Tree-sitter and legacy syntax. Space ui inspects
the highlights under the cursor. Other languages use built-in syntax.

Run `nvim -l tests/groups.lua`, `nvim -l tests/jelly.lua`, `nvim -l tests/explorer.lua`, `nvim -l tests/windows.lua`, and `nvim -l tests/themes.lua` from this directory.

### Setup and rollback

Install optional tools with `sudo apt install ripgrep fzf` on Mint or put
the binaries in ~/.local/bin on PATH. Without fzf use :find and :browse oldfiles.
Run `/usr/bin/python3 profile.py` once on Mint to add the optional profile.
Remove it through GNOME Terminal Preferences. To disable the workspace,
remove the eight requires after config.lsp in init.lua and restore
`vim.cmd.colorscheme('habamax')`. Remove the user-local fzf binary only
if installed specifically for this config.

Bundled colors/gruvbox.vim comes from [morhetz/gruvbox](https://github.com/morhetz/gruvbox/tree/ef8864bb42bf244f0295d1c5a403b27e3d139695)
at revision ef8864b (MIT/X11).

| Action | Command or keys |
| --- | --- |
| Browse files | `Space cd` |
| Find a file below the current directory | `:find filename` (Tab completes) |
| List or switch open buffers | `:ls`, `:buffer NAME`, `:bnext`, `:bprevious` |
| Search the current directory with ripgrep | `:grep pattern .`, then `:copen` |
| Go to a definition or show hover documentation | `gd` or `K` |
| Go to the previous or next diagnostic | `[d` or `]d` |
| Request completion in Insert mode | `Ctrl-X Ctrl-O` |

Start Neovim from the project directory for file search. Language features activate
when the matching executable is on the launching shell's PATH. Check with
`:checkhealth lsp` or list clients with
`:lua print(vim.inspect(vim.lsp.get_active_clients({bufnr = 0})))`.

## Language tools

- **C and C++** use Mint's `clangd` package (`sudo apt install clangd`). Projects
  with custom include paths or compiler flags should generate a
  `compile_commands.json` with their build system.
- **Rust** uses rustup's stable toolchain (1.100.1 at setup) and its `rust-analyzer` and `rust-src`
  components. For a project that pins a toolchain, install the components for
  that toolchain as needed. Rustup puts its executables in `~/.cargo/bin`.
  Open a fresh shell after installation or run `. ~/.cargo/env`.
- **Zig** uses Zig 0.17.1 and ZLS 0.17.0. Update them together when moving to
  another Zig release line.
- **Lua** uses Lua Language Server 3.19.2. This Neovim config is treated as LuaJIT code
  with the `vim` global.

Standalone Zig, ZLS, and LuaLS binaries are exposed through `~/.local/bin`.
Check the installed versions with `clangd --version`, `rustc --version`,
`rust-analyzer --version`, `zig version`, `zls --version`, and
`lua-language-server --version`. Update tools explicitly outside Neovim.

Zig files use the bundled filetype settings with format-on-save disabled.
Use `zig fmt` explicitly when you want to format them.

## File groups

Each workspace is a tab with its own files and splits. Click a workspace
number or the trailing `+` in the top bar. An empty unnamed workspace goes
away when you leave it unless it still holds a special pane. Give it a
name to keep it. Clear its name to unpin it.

| Normal mode | Action |
|---|---|
| Alt+k / Alt+j | Previous / next workspace |
| Alt+h / Alt+l or H / L | Previous / next file in this workspace |
| Alt+Shift+k / Alt+Shift+j | Move the file up / down one workspace and follow it |
| Space w1–w9 | Jump to a numbered workspace |
| Space wn / wa | Open a fresh workspace / name the current one |
| Space ww / wx | List workspaces with their files / close the current workspace |
| Space uj | Toggle jelly cursor motion for this session |

Open the same file in two groups to share edits. Space fb, Space 1–9,
Space bb and the file close commands use the current group. A dot beside
a workspace marks unsaved changes. Save these before closing the group.
Existing saved tabs become groups on restore. Extra hidden files join the
first group. Empty named groups persist between sessions.

The jelly effect uses a brief trail of shaded blocks in Normal mode.
It follows the theme's cursor-line number color and leaves the real cursor
at the destination. It starts enabled and skips scrolling and window changes.

## Workspace controls

Vertical splits open on the right and horizontal splits below. Drag a vertical
divider or the status line between stacked windows to resize panes.

In Normal mode or while typing in a terminal, use Alt+Left/Right to shrink
or grow the focused pane by five columns and Alt+Down/Up to shrink or grow
it by three rows. These shortcuts also work in the file explorer. In Normal
mode, Space followed by an arrow does the same thing.

Space sm maximizes the pane and restores its
size on a second press. Changing the layout clears the saved sizes.
Space se equalizes panes.

| Normal mode | Action |
|---|---|
| Space ws / wr / wd | Save workspace / confirm restore / confirm deletion |
| Space d | Show diagnostics |
| gr / Space rn | References / rename |
| Space ca / cf | Code actions / manual formatting |
| [c / ]c | Previous / next Git change, or native diff navigation |
| Space ug | Toggle Git signs |

A normal interactive exit saves the open readable files, tabs, split sizes,
active pane and cursor positions for the launch directory. Start bare
`nvim` there to restore. Starting with file arguments skips loading but
still saves on exit. Headless and stdin runs skip automatic sessions.
Shell processes, special panes and unsaved text are excluded. Save edits
before manual restore. Deleting a session prevents autosave until restart.

Check `:echo stdpath('state')` for the location of `workspaces/` (JSON
layout files) and `undo/` (persistent edit history). Keep this directory
private and writable. If a layout fails to load, use Space wd to clear
it. Use `:set undofile? undodir?` to check undo storage.

Space fg and Space / run ripgrep in the background. A new search cancels
the previous one. Without ripgrep the built-in search runs synchronously.
The statusline shows nonzero errors, warnings, information and hints as
E/W/I/H. LSP shortcuts depend on server support. Formatting is manual.

With Git installed the statusline shows the branch or detached commit.
Gutter marks compare tracked text to the index (+ added, ~ changed,
_ deleted). Untracked files and files larger than 2 MiB on disk skip
signs. Return focus to Neovim to refresh after external Git changes.

## Explorer

Space e toggles a left Netrw tree rooted at the working directory.
Space E opens the current file's parent and selects the file. Browsing
keeps the working directory unchanged. The sidebar stays out of workspace
snapshots. Space cd still opens the current file's directory in place.

| In the explorer | Action |
|---|---|
| Enter | Expand a directory or open a file in the last editor pane |
| v / o | Open in a vertical / horizontal split |
| - / Ctrl+l | Parent directory / move right into the editor |
| % / d | Create a file / directory |
| R / D | Rename / delete with confirmation |

## Appearance and syntax

Press **Space uc** for 17 curated choices or **Space uC** for the full
installed list. Type a name, variant, or background such as `moon` or
`light` to filter. The dot marks the theme active when the picker opened.
The arrow follows the current preview.

| Family | Variants |
|---|---|
| Tokyo Night | Night, Storm, Moon, Day |
| Darcula | Classic JetBrains colors |
| Dracula | Classic |
| Catppuccin | Mocha, Macchiato, Frappé, Latte |
| Gruvbox | Dark, Light |
| Nord | Classic |
| One Dark | Classic |
| Rosé Pine | Main, Moon, Dawn |

The [pinned theme sources](themes/README.md) and their licenses are bundled
locally. No plugin manager or startup download is required. Use Up/Down
or Ctrl+p/Ctrl+n for live previews. Enter saves the theme globally and Esc
cancels. Space ub switches light/dark where supported.
Returning from Day, Latte or Dawn selects Night, Mocha or Main respectively.

Space ut toggles between the theme’s native background and the terminal
background. Leave transparency off to see each theme’s own colors, even
inside the Gruvbox terminal profile. Existing transparency preferences
are preserved. No terminal profile settings are changed.

The default is dark Gruvbox with its native background. Preferences live in
`appearance.json` under `:echo stdpath('state')`. A temporary change with
`:colorscheme desert` also refreshes the islands. To customize their
palette, edit `paint()` in `lua/config/theme.lua`.

### Checking theme updates

Bundled runtime files take priority over system copies. Updates are manual.
After changing Neovim or any pinned theme, run `nvim -l tests/themes.lua`
from this directory. It uses isolated preferences, loads all 17 variants in
both directions, compares native colors and checks transparency. Review
palette changes against upstream before updating expected values.
If a saved theme fails to load, startup tries Gruvbox and then Habamax.

### Syntax highlighting

Space ui inspects highlighting under the cursor. Space us switches between
Tree-sitter and built-in syntax in the current buffer. Tree-sitter requires
both a locally installed parser and highlight queries. On this Mint setup
they cover Lua, C, Vimscript, Vim help and queries. Other languages such
as Rust, C++ and Zig use traditional syntax. Files over 2 MiB on disk
skip automatic Tree-sitter highlighting. No parser downloads run.

Edit `highlights()` in `lua/config/syntax.lua` for shared styles. For
example, add the following at the end of that function to make string
literals bold while retaining the theme's String color.

```lua
local strings = vim.api.nvim_get_hl(0, { name = 'String', link = false })
strings.bold = true
vim.api.nvim_set_hl(0, 'String', strings)
```

A more specific Tree-sitter capture or LSP semantic token can override
a general style. Use Space ui to identify the active group.
