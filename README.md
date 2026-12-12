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
| Space e / cd | Browse working directory / current file's directory |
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

### Setup and rollback

Install optional tools with `sudo apt install ripgrep fzf` on Mint or put
the binaries in ~/.local/bin on PATH. Without fzf use :find and :browse oldfiles.
Run `/usr/bin/python3 profile.py` once on Mint to add the optional profile.
Remove it through GNOME Terminal Preferences. To disable the workspace,
remove the seven requires after config.lsp in init.lua and restore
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

## Workspace controls

Vertical splits open on the right and horizontal splits below. Press Space
then an arrow key to shrink or grow width (left/right, five columns) or
height (down/up, three rows). Space sm maximizes the pane and restores its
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
