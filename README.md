# Neovim on Linux Mint

Open files with `nvim path/to/file`. This config uses Mint's Neovim 0.9.5 and
its bundled runtime. It starts offline, with or without language servers.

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
