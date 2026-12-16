#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# KONFIGURACJA DOMYŚLNA (podmień na adres swojego repozytorium na GitHubie)
# ==============================================================================
REPO_URL="${NVIM_CONFIG_REPO:-https://github.com/TWOJ_NICK/nvim-config.git}"
INSTALL_PREFIX="${HOME}/.local"
BIN_DIR="${INSTALL_PREFIX}/bin"
OPT_DIR="${INSTALL_PREFIX}/opt"
CONFIG_DIR="${HOME}/.config/nvim"

FORCE_OS="auto"
FORCE_ARCH="auto"
FORCE_TERMINAL="auto"
SKIP_FONTS=0
SKIP_TREESITTER=0

# ==============================================================================
# POMOC I PARSOWANIE FLAG
# ==============================================================================
usage() {
  cat <<'EOF'
Użycie: install.sh [OPCJE]

Opcje:
  --os <auto|linux|wsl|macos>
      Wymusza system docelowy (domyślnie: wykrywany automatycznie).
  --arch <auto|x86_64|arm64>
      Wymusza architekturę CPU (domyślnie: wykrywana automatycznie).
  --terminal <auto|linux|wt|iterm2|putty|simple>
      Wymusza tryb terminala:
        linux   - instalacja czcionek w ~/.local/share/fonts + fc-cache
        wt      - instalacja czcionek w Windows + konfiguracja Windows Terminal (WSL)
        iterm2  - instalacja czcionek w ~/Library/Fonts + Dynamic Profile iTerm2 (macOS)
        putty   - tryb SSH/PuTTY (pomija czcionki na serwerze, włącza tryb kompatybilny)
        simple  - prosty terminal / TTY (pomija czcionki, bezpieczne kolory i ramki)
  --repo <URL>
      Własny adres Git repozytorium z konfiguracją Neovima.
  --no-fonts
      Pomija pobieranie i instalację czcionki 0xProto Nerd Font.
  --no-ts
      Pomija instalację narzędzia tree-sitter-cli.
  -h, --help
      Wyświetla tę pomoc.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --os)         FORCE_OS="$2"; shift 2 ;;
    --arch)       FORCE_ARCH="$2"; shift 2 ;;
    --terminal)   FORCE_TERMINAL="$2"; shift 2 ;;
    --repo)       REPO_URL="$2"; shift 2 ;;
    --no-fonts)   SKIP_FONTS=1; shift ;;
    --no-ts)      SKIP_TREESITTER=1; shift ;;
    -h|--help)    usage; exit 0 ;;
    *)            echo "Nieznana opcja: $1" >&2; usage; exit 1 ;;
  esac
done

log()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[UWAGA]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[BŁĄD]\033[0m %s\n' "$*" >&2; exit 1; }

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || err "Brak wymaganego narzędzia: '$1'. Zainstaluj je i uruchom skrypt ponownie."
}

# ==============================================================================
# 1. WYKRYWANIE PLATFORMY, ARCHITEKTURY I TERMINALA
# ==============================================================================
detect_os() {
  if [[ "$FORCE_OS" != "auto" ]]; then
    echo "$FORCE_OS"
    return
  fi

  case "$(uname -s)" in
    Darwin) echo "macos" ;;
    Linux)
      if [[ -n "${WSL_DISTRO_NAME:-}" ]] || grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
        echo "wsl"
      else
        echo "linux"
      fi
      ;;
    *) err "Nieobsługiwany system: $(uname -s). Użyj flagi --os." ;;
  esac
}

detect_arch() {
  if [[ "$FORCE_ARCH" != "auto" ]]; then
    echo "$FORCE_ARCH"
    return
  fi

  case "$(uname -m)" in
    x86_64|amd64)  echo "x86_64" ;;
    arm64|aarch64) echo "arm64" ;;
    *) err "Nieobsługiwana architektura: $(uname -m). Użyj flagi --arch." ;;
  esac
}

detect_terminal() {
  local os="$1"
  if [[ "$FORCE_TERMINAL" != "auto" ]]; then
    echo "$FORCE_TERMINAL"
    return
  fi

  local term="${TERM:-}"
  if [[ "$term" == putty* ]]; then
    echo "putty"
  elif [[ "$term" =~ ^(dumb|vt100|vt220|linux|ansi)$ ]] || [[ -z "$term" ]]; then
    echo "simple"
  elif [[ -n "${SSH_CONNECTION:-}" || -n "${SSH_TTY:-}" ]]; then
    echo "simple"
  elif [[ "$os" == "wsl" || -n "${WT_SESSION:-}" ]]; then
    echo "wt"
  elif [[ "$os" == "macos" && ( "${TERM_PROGRAM:-}" == "iTerm.app" || -d "/Applications/iTerm.app" ) ]]; then
    echo "iterm2"
  elif [[ "$os" == "macos" ]]; then
    echo "macos-default"
  else
    echo "linux"
  fi
}

OS="$(detect_os)"
ARCH="$(detect_arch)"
TERMINAL="$(detect_terminal "$OS")"

case "$OS" in linux|wsl|macos) ;; *) err "Niepoprawna wartość --os: $OS" ;; esac
case "$ARCH" in x86_64|arm64) ;; *) err "Niepoprawna wartość --arch: $ARCH" ;; esac
case "$TERMINAL" in linux|wt|iterm2|macos-default|putty|simple) ;; *) err "Niepoprawna wartość --terminal: $TERMINAL" ;; esac

log "Wykryte środowisko: OS=${OS} | ARCH=${ARCH} | TERMINAL=${TERMINAL}"

need_cmd curl
need_cmd tar
need_cmd git
if [[ "$SKIP_FONTS" -eq 0 || "$SKIP_TREESITTER" -eq 0 ]]; then
  need_cmd unzip
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
mkdir -p "$BIN_DIR" "$OPT_DIR"

# ==============================================================================
# 2. INSTALACJA NAJNOWSZEGO NEOVIMA (STABLE Z GITHUB RELEASES)
# ==============================================================================
install_neovim() {
  log "Pobieranie najnowszej stabilnej wersji Neovim (${OS}/${ARCH})..."
  local asset=""
  if [[ "$OS" == "macos" ]]; then
    asset="nvim-macos-${ARCH}.tar.gz"
  else
    asset="nvim-linux-${ARCH}.tar.gz"
  fi

  local url="https://github.com/neovim/neovim/releases/latest/download/${asset}"
  local archive="${TMP_DIR}/${asset}"
  local target_dir="${OPT_DIR}/nvim"

  curl -fL --progress-bar "$url" -o "$archive"
  rm -rf "$target_dir"
  mkdir -p "$target_dir"
  tar -xzf "$archive" -C "$target_dir" --strip-components=1

  if [[ "$OS" == "macos" ]] && command -v xattr >/dev/null 2>&1; then
    xattr -cr "$target_dir" 2>/dev/null || true
  fi

  ln -sf "${target_dir}/bin/nvim" "${BIN_DIR}/nvim"
  log "Zainstalowano: $("${BIN_DIR}/nvim" --version | head -n 1)"
}

# ==============================================================================
# 3. INSTALACJA TREE-SITTER-CLI (WYMAGANE PRZEZ NVIM-TREESITTER NA NVIM 0.12)
# ==============================================================================
install_treesitter_cli() {
  [[ "$SKIP_TREESITTER" -eq 1 ]] && return
  log "Pobieranie najnowszego tree-sitter-cli..."

  local ts_arch="x64"
  [[ "$ARCH" == "arm64" ]] && ts_arch="arm64"
  local ts_os="linux"
  [[ "$OS" == "macos" ]] && ts_os="macos"

  local asset="tree-sitter-cli-${ts_os}-${ts_arch}.zip"
  local url="https://github.com/tree-sitter/tree-sitter/releases/latest/download/${asset}"

  if curl -fLsS "$url" -o "${TMP_DIR}/${asset}"; then
    unzip -oq "${TMP_DIR}/${asset}" -d "${TMP_DIR}/ts"
    install -m 755 "${TMP_DIR}/ts/tree-sitter" "${BIN_DIR}/tree-sitter"
    log "Zainstalowano: $("${BIN_DIR}/tree-sitter" --version)"
  else
    warn "Nie udało się pobrać tree-sitter-cli z ${url}. Możesz doinstalować go ręcznie później."
  fi
}

# ==============================================================================
# 4. INSTALACJA CZCIONKI 0xProto NERD FONT + KONFIGURACJA TERMINALA
# ==============================================================================
download_0xproto() {
  local dest="$1"
  local zip_path="${TMP_DIR}/0xProto.zip"
  if [[ ! -f "$zip_path" ]]; then
    log "Pobieranie czcionki 0xProto Nerd Font..."
    curl -fL --progress-bar \
      "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/0xProto.zip" \
      -o "$zip_path"
  fi
  mkdir -p "$dest"
  unzip -oq "$zip_path" '*.ttf' -d "$dest"
}

setup_windows_terminal_wsl() {
  if ! command -v powershell.exe >/dev/null 2>&1; then
    warn "Brak powershell.exe w PATH — pomiń automatyczną instalację czcionki w Windows lub zainstaluj 0xProto ręcznie."
    return
  fi

  local font_stage="${TMP_DIR}/0xProto"
  download_0xproto "$font_stage"
  local win_stage
  win_stage="$(wslpath -w "$font_stage")"

  log "Instalowanie 0xProto Nerd Font w Windows (profil użytkownika, bez UAC) i konfiguracja Windows Terminal..."
  powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "
    \$ErrorActionPreference = 'Stop'
    \$src = '${win_stage}'
    \$fontDir = Join-Path \$env:LOCALAPPDATA 'Microsoft\\Windows\\Fonts'
    New-Item -ItemType Directory -Force -Path \$fontDir | Out-Null
    \$regPath = 'HKCU:\\Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts'
    New-Item -Path \$regPath -Force | Out-Null

    Get-ChildItem -Path \$src -Filter '*.ttf' | ForEach-Object {
      \$dst = Join-Path \$fontDir \$_.Name
      Copy-Item -Path \$_.FullName -Destination \$dst -Force
      \$displayName = \$_.BaseName + ' (TrueType)'
      New-ItemProperty -Path \$regPath -Name \$displayName -Value \$dst -PropertyType String -Force | Out-Null
    }

    \$candidates = @(
      (Join-Path \$env:LOCALAPPDATA 'Packages\\Microsoft.WindowsTerminal_8wekyb3d8bbwe\\LocalState\\settings.json'),
      (Join-Path \$env:LOCALAPPDATA 'Packages\\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\\LocalState\\settings.json'),
      (Join-Path \$env:LOCALAPPDATA 'Microsoft\\Windows Terminal\\settings.json')
    )
    \$wtSettings = \$candidates | Where-Object { Test-Path \$_ } | Select-Object -First 1
    if (\$wtSettings) {
      Copy-Item \$wtSettings (\$wtSettings + '.bak') -Force
      try {
        \$raw = (Get-Content \$wtSettings -Raw) -replace '(?m)^\\s*//.*\$', ''
        \$json = \$raw | ConvertFrom-Json
        if (-not \$json.profiles.defaults) {
          \$json.profiles | Add-Member -NotePropertyName defaults -NotePropertyValue ([PSCustomObject]@{}) -Force
        }
        \$json.profiles.defaults | Add-Member -NotePropertyName font -NotePropertyValue ([PSCustomObject]@{ face = '0xProto Nerd Font Mono' }) -Force
        \$json.profiles.defaults | Add-Member -NotePropertyName opacity -NotePropertyValue 85 -Force
        \$json.profiles.defaults | Add-Member -NotePropertyName useAcrylic -NotePropertyValue \$true -Force
        \$json | ConvertTo-Json -Depth 32 | Set-Content -Path \$wtSettings -Encoding UTF8
        Write-Host 'Zaktualizowano Windows Terminal settings.json (kopia: settings.json.bak).'
      } catch {
        Write-Warning 'Nie udało się automatycznie sparsować settings.json (np. komentarze JSONC). Ustaw czcionkę 0xProto Nerd Font Mono ręcznie w Ustawieniach WT.'
      }
    }
  " || warn "Konfiguracja Windows Terminal nie powiodła się — ustaw czcionkę 0xProto Nerd Font Mono ręcznie w WT."
}

setup_macos_fonts_and_iterm2() {
  local font_dir="${HOME}/Library/Fonts"
  download_0xproto "$font_dir"
  log "Zainstalowano 0xProto Nerd Font w ${font_dir}."

  if [[ "$TERMINAL" == "iterm2" ]]; then
    local dp_dir="${HOME}/Library/Application Support/iTerm2/DynamicProfiles"
    mkdir -p "$dp_dir"
    cat > "${dp_dir}/nvim-0xproto.json" <<'EOF'
{
  "Profiles": [
    {
      "Name": "Neovim 0xProto",
      "Guid": "7d8c9a12-0xpr-4e21-9b81-nvim0xproto01",
      "Normal Font": "0xProtoNFM-Regular 13",
      "Use Non-ASCII Font": false,
      "Transparency": 0.12,
      "Blur": true,
      "Terminal Type": "xterm-256color"
    }
  ]
}
EOF
    log "Dodano profil dynamiczny iTerm2: 'Neovim 0xProto' (wybierz go w iTerm2 -> Profiles)."
  fi
}

setup_linux_fonts() {
  local font_dir="${HOME}/.local/share/fonts/0xProto"
  download_0xproto "$font_dir"
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$font_dir"
  fi
  log "Zainstalowano 0xProto Nerd Font w ${font_dir}."
  echo "  -> Wybierz '0xProto Nerd Font Mono' w ustawieniach swojego terminala Linux (GNOME Terminal, Kitty, Alacritty, Konsole)."
}

setup_terminal_and_fonts() {
  if [[ "$TERMINAL" == "putty" || "$TERMINAL" == "simple" ]]; then
    log "Tryb ${TERMINAL}: pomijam instalację czcionek na tej maszynie (czcionkę renderuje terminal klienta)."
    echo "  -> Jeśli łączysz się przez PuTTY i chcesz ikony, zainstaluj 0xProto na swoim Windowsie i ustaw w PuTTY -> Window -> Appearance."
    return
  fi

  [[ "$SKIP_FONTS" -eq 1 ]] && return

  case "$TERMINAL" in
    wt)            setup_windows_terminal_wsl ;;
    iterm2|macos-default) setup_macos_fonts_and_iterm2 ;;
    linux)         setup_linux_fonts ;;
  esac
}

# ==============================================================================
# 5. POBRANIE / AKTUALIZACJA KONFIGURACJI NEOVIMA Z GITHUBA
# ==============================================================================
install_config() {
  log "Instalacja konfiguracji Neovima w ${CONFIG_DIR}..."
  mkdir -p "$(dirname "$CONFIG_DIR")"

  if [[ -d "${CONFIG_DIR}/.git" ]]; then
    local current_remote
    current_remote="$(git -C "$CONFIG_DIR" remote get-url origin 2>/dev/null || true)"
    if [[ "$current_remote" == "$REPO_URL" ]]; then
      git -C "$CONFIG_DIR" pull --ff-only || warn "Nie udało się automatycznie zrobić git pull (lokalne zmiany w ${CONFIG_DIR})."
    else
      local backup="${CONFIG_DIR}.bak.$(date +%Y%m%d%H%M%S)"
      warn "Istnieje inne repozytorium w ${CONFIG_DIR} — przenoszę do ${backup}."
      mv "$CONFIG_DIR" "$backup"
      git clone "$REPO_URL" "$CONFIG_DIR"
    fi
  elif [[ -e "$CONFIG_DIR" ]]; then
    local backup="${CONFIG_DIR}.bak.$(date +%Y%m%d%H%M%S)"
    warn "Istniejący config przeniesiony do ${backup}."
    mv "$CONFIG_DIR" "$backup"
    git clone "$REPO_URL" "$CONFIG_DIR"
  else
    git clone "$REPO_URL" "$CONFIG_DIR"
  fi

  # Znacznik dla init.lua przy wymuszonym/wykrytym prostym terminalu
  if [[ "$TERMINAL" == "putty" || "$TERMINAL" == "simple" ]]; then
    touch "${CONFIG_DIR}/.simple-terminal"
    log "Utworzono znacznik ${CONFIG_DIR}/.simple-terminal (bezpieczne kolory i ramki w init.lua)."
  else
    rm -f "${CONFIG_DIR}/.simple-terminal"
  fi
}

# ==============================================================================
# 6. DODANIE ~/.local/bin NA POCZĄTEK PATH
# ==============================================================================
ensure_path() {
  local path_line='export PATH="$HOME/.local/bin:$PATH"'
  local updated=0

  for rc in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
    if [[ -f "$rc" ]] && ! grep -Fq '.local/bin' "$rc"; then
      printf '\n# Neovim & narzędzia lokalne\n%s\n' "$path_line" >> "$rc"
      updated=1
    fi
  done

  if [[ "$updated" -eq 1 ]] || [[ ":$PATH:" != *":${BIN_DIR}:"* ]]; then
    warn "Upewnij się, że ~/.local/bin jest na początku PATH. Uruchom teraz: export PATH=\"\$HOME/.local/bin:\$PATH\" lub otwórz nowy terminal."
  fi
}

# ==============================================================================
# URUCHOMIENIE
# ==============================================================================
install_neovim
install_treesitter_cli
setup_terminal_and_fonts
install_config
ensure_path

log "Gotowe!"
if ! command -v clangd >/dev/null 2>&1; then
  warn "W systemie nie znaleziono 'clangd' (wymagany do LSP C/C++). Zainstaluj go przez apt/pacman/brew."
fi
echo "Uruchom teraz 'nvim' — vim.pack pobierze wtyczki z init.lua (zatwierdź klawiszem 'a')."
