# Neovim 0.12 Config (C/C++ & CMake)

Minimalistyczna, przenośna konfiguracja Neovima 0.12 z natywnym LSP (`clangd`), `blink.cmp`, `nvim-treesitter`, motywem `gruvbox` (przezroczyste tło) oraz automatycznym instalatorem dla Linuxa, WSL (Windows Terminal), macOS (iTerm2) i sesji SSH / PuTTY.

## Szybka instalacja

Automatyczne wykrywanie systemu, architektury i terminala:

```bash
curl -fsSL [https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh](https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh) | bash
```

Po instalacji uruchom `nvim` — wbudowany menedżer `vim.pack` zapyta o pobranie wtyczek (zatwierdź klawiszem `a`, a następnie zrestartuj edytor).

## Wymuszenie systemu lub terminala

Flagi przekazuje się po `-s --`:

```bash
# WSL + Windows Terminal
curl -fsSL [https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh](https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh) | bash -s -- --os wsl --terminal wt

# macOS + iTerm2 (Apple Silicon)
curl -fsSL [https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh](https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh) | bash -s -- --os macos --arch arm64 --terminal iterm2

# Zdalny serwer SSH / PuTTY (bez instalacji czcionek, bezpieczne kolory)
curl -fsSL [https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh](https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh) | bash -s -- --os linux --terminal putty

# Desktop Linux bez pobierania czcionki
curl -fsSL [https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh](https://raw.githubusercontent.com/Yabkoy/nvim-config/main/install.sh) | bash -s -- --os linux --no-fonts
```

| Flaga | Wartości | Działanie |
|---|---|---|
| `--os` | `auto`, `linux`, `wsl`, `macos` | Wymusza system docelowy |
| `--arch` | `auto`, `x86_64`, `arm64` | Wymusza architekturę procesora |
| `--terminal` | `auto`, `linux`, `wt`, `iterm2`, `putty`, `simple` | Wybiera konfigurację czcionki i tryb kolorów |
| `--no-fonts` | — | Pomija pobieranie czcionki `0xProto Nerd Font` |
| `--no-ts` | — | Pomija instalację `tree-sitter-cli` |
| `-h`, `--help` | — | Wyświetla pełną pomoc skryptu |

## Co instaluje skrypt

* **Neovim (latest stable)** — w `~/.local/bin/nvim` (bez potrzeby `sudo`).
* **`tree-sitter-cli`** — w `~/.local/bin/tree-sitter` (wymagany przez `nvim-treesitter`).
* **0xProto Nerd Font** — automatycznie na Linuxie, WSL (Windows + Windows Terminal) oraz macOS (Fonts + profil iTerm2); pomijany w trybie `putty` / `simple`.
* **Konfigurację (`init.lua`)** — klonowaną lub aktualizowaną w `~/.config/nvim`.

## Wymagania systemowe

* Do uruchomienia instalatora: `curl`, `git`, `tar`, `unzip`.
* Do pełnego działania LSP w C/C++: zainstalowany w systemie `clangd` (np. `sudo apt install clangd` / `brew install llvm`) oraz eksport bazy kompilacji w CMake:
  ```cmake
  set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
  ```

## Najważniejsze skróty (`Leader` = `Spacja`)

| Skrót | Działanie |
|---|---|
| `Tab` | Akceptacja podpowiedzi / następny parametr funkcji (`blink.cmp`) |
| `K` | Dokumentacja symbolu pod kursorem |
| `gd` / `gD` / `gi` | Definicja / deklaracja / implementacja |
| `Alt + o` | Przełączanie plik źródłowy `.cpp` <-> nagłówek `.h` |
| `Spacja` + `rn` | Zmiana nazwy symbolu w projekcie |
| `Spacja` + `ca` | Szybkie poprawki (*Code Actions*) |
| `Spacja` + `f` | Formatowanie pliku |
| `gl` / `]d` / `[d` | Podgląd błędu w linii / następny / poprzedni błąd |
| `Spacja` + `q` | Lista wszystkich błędów w pliku |
| `Ctrl + h/j/k/l` | Nawigacja między podzielonymi oknami |
