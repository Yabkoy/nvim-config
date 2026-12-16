🌐 **English** | [Polski](README.pl.md)

# Neovim 0.12 Config (C/C++ & CMake)

A minimalist, portable Neovim 0.12 configuration featuring native LSP (`clangd`), `blink.cmp`, `nvim-treesitter`, the `gruvbox` theme (transparent background), and an automated installer for Linux, WSL (Windows Terminal), macOS (iTerm2), and SSH / PuTTY sessions.

## Quick Installation

Automatic OS, architecture, and terminal detection:

```bash
curl -fsSL "https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh" | bash
```

After installation, run `nvim` — the built-in `vim.pack` manager will prompt you to install the plugins (confirm with `a`, then restart the editor).

## Overriding OS or Terminal

Pass flags after `-s --`:

```bash
# WSL + Windows Terminal
curl -fsSL "https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh" | bash -s -- --os wsl --terminal wt

# macOS + iTerm2 (Apple Silicon)
curl -fsSL "https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh" | bash -s -- --os macos --arch arm64 --terminal iterm2

# Remote SSH / PuTTY server (no font installation, safe colors)
curl -fsSL "https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh" | bash -s -- --os linux --terminal putty

# Desktop Linux without downloading fonts
curl -fsSL "https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh" | bash -s -- --os linux --no-fonts
```

| Flag | Values | Description |
|---|---|---|
| `--os` | `auto`, `linux`, `wsl`, `macos` | Forces the target operating system |
| `--arch` | `auto`, `x86_64`, `arm64` | Forces the CPU architecture |
| `--terminal` | `auto`, `linux`, `wt`, `iterm2`, `putty`, `simple` | Selects font configuration and color mode |
| `--no-fonts` | — | Skips downloading `0xProto Nerd Font` |
| `--no-ts` | — | Skips installing `tree-sitter-cli` |
| `-h`, `--help` | — | Displays the full script help message |

## What the Script Installs

* **Neovim (latest stable)** — in `~/.local/bin/nvim` (no `sudo` required).
* **`tree-sitter-cli`** — in `~/.local/bin/tree-sitter` (required by `nvim-treesitter`).
* **0xProto Nerd Font** — installed automatically on Linux, WSL (Windows + Windows Terminal), and macOS (Fonts + iTerm2 profile); skipped in `putty` / `simple` mode.
* **Configuration (`init.lua`)** — cloned or updated in `~/.config/nvim`.

## System Requirements

* To run the installer: `curl`, `git`, `tar`, `unzip`.
* For full C/C++ LSP support: system-installed `clangd` (e.g., `sudo apt install clangd` / `brew install llvm`) and compilation database export in CMake:
  ```cmake
  set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
  ```

## Keybindings (`Leader` = `Space`)

| Shortcut | Action |
|---|---|
| `Tab` | Accept completion / jump to next function parameter (`blink.cmp`) |
| `K` | Show documentation for symbol under cursor |
| `gd` / `gD` / `gi` | Go to definition / declaration / implementation |
| `Alt + o` | Switch between `.cpp` source and `.h` header file |
| `Space` + `rn` | Rename symbol across the project |
| `Space` + `ca` | Code Actions |
| `Space` + `f` | Format file |
| `gl` / `]d` / `[d` | Show line diagnostics / next / previous diagnostic |
| `Space` + `q` | Open diagnostics list for the current file |
| `Ctrl + h/j/k/l` | Navigate between split windows |
