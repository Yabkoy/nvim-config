-- ============================================================================
-- 1. KLAWISZ LEADER (musi być ustawiony przed wtyczkami i skrótami)
-- ============================================================================
-- Wykrywanie prostego terminala (PuTTY, TTY, brak True Color lub znacznik z install.sh)
local term = vim.env.TERM or ''
local colorterm = vim.env.COLORTERM or ''
local has_truecolor = (colorterm == 'truecolor' or colorterm == '24bit')
local marker_simple = vim.fn.filereadable(vim.fn.stdpath('config') .. '/.simple-terminal') == 1
local is_simple_term = vim.env.NVIM_SIMPLE_TERM == '1'
  or marker_simple
  or term:match('^putty') ~= nil
  or term == 'dumb'
  or term == 'vt100'
  or term == 'linux'

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- ============================================================================
-- 2. PODSTAWOWE USTAWIENIA EDYTORA
-- ============================================================================
vim.o.number = true          -- numery linii
vim.o.relativenumber = true  -- relatywne numery (wygodne przy 5j, 10k itp.)
vim.o.mouse = 'a'            -- obsługa myszy we wszystkich trybach
vim.o.clipboard = 'unnamedplus' -- synchronizacja ze schowkiem systemowym
vim.o.undofile = true        -- historia cofania (u) zachowana nawet po zamknięciu pliku

-- Wcięcia (standard 4 spacje dla C/C++)
vim.o.expandtab = true
vim.o.shiftwidth = 4
vim.o.tabstop = 4
vim.o.smartindent = true

-- Wyszukiwanie
vim.o.ignorecase = true      -- ignoruj wielkość liter przy szukaniu
vim.o.smartcase = true       -- ...chyba że wpiszesz wielką literę

-- Wygląd i ergonomia
vim.o.termguicolors = has_truecolor or not is_simple_term
vim.o.background = 'dark'
vim.o.signcolumn = 'yes'     -- stały margines na ikony błędów (brak skakania tekstu)
vim.o.cursorline = true      -- podświetlenie bieżącej linii
vim.o.scrolloff = 8          -- min. 8 linii marginesu przy przewijaniu
vim.o.splitright = true      -- nowe pionowe podziały otwierają się po prawej
vim.o.splitbelow = true      -- nowe poziome podziały otwierają się na dole
vim.o.updatetime = 250       -- szybsza reakcja diagnostyki i podświetleń
vim.o.winborder = is_simple_term and 'single' or 'rounded'

-- ============================================================================
-- 3. WTYCZKI (wbudowany menedżer vim.pack z Neovim 0.12)
-- ============================================================================
-- Automatyczne :TSUpdate przy instalacji/aktualizacji nvim-treesitter
-- (musi być zadeklarowane PRZED vim.pack.add)
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == 'nvim-treesitter' and (kind == 'install' or kind == 'update') then
      if not ev.data.active then
        vim.cmd.packadd('nvim-treesitter')
      end
      vim.cmd('TSUpdate')
    end
  end,
})


vim.pack.add({
  { src = 'https://github.com/neovim/nvim-lspconfig' },
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range('^1') },
  { src = 'https://github.com/ellisonleao/gruvbox.nvim' },
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
})



-- ============================================================================
-- 4. MOTYW KOLORYSTYCZNY (Gruvbox + przezroczystość terminala)
-- ============================================================================
require('gruvbox').setup({
  contrast = '', -- 'hard', 'soft' lub '' (medium)
  transparent_mode = not is_simple_term,
})
vim.cmd.colorscheme('gruvbox')

-- Wyraźna ramka dla okien pływających (K, błędy)
if not is_simple_term then
  vim.api.nvim_set_hl(0, 'FloatBorder', { fg = '#a89984', bg = 'NONE' })
end

-- ============================================================================
-- 5. PODPOWIADANIE KODU (blink.cmp)
-- ============================================================================
local border_style = is_simple_term and 'single' or 'rounded'

require('blink.cmp').setup({
  keymap = { preset = 'super-tab' }, -- Tab akceptuje podpowiedź; zmień na 'enter' jeśli wolisz Enter
  appearance = {
    nerd_font_variant = 'mono',
  },
  completion = {
    menu = { border = 'rounded' },
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
      window = { border = 'rounded' },
    },
  },
  signature = {
    enabled = true,
    window = { border = 'rounded' },
  },
  sources = {
    default = { 'lsp', 'path', 'snippets', 'buffer' },
  },
})


-- ============================================================================
-- 6. DIAGNOSTYKA (błędy i ostrzeżenia)
-- ============================================================================
vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { spacing = 4, source = 'if_many' },
  float = { border = 'rounded', source = 'if_many' },
})

-- ============================================================================
-- 7. SERWER LSP (clangd dla C/C++)
-- ============================================================================
-- TREESITTER (kolorowanie składni i wcięcia dla C/C++ i CMake)
-- ============================================================================
-- Instaluje brakujące parsery w tle (jeśli już są na dysku, nic nie robi)
require('nvim-treesitter').install({ 'c', 'cpp', 'cmake' })

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('UserTreesitter', { clear = true }),
  pattern = { 'c', 'cpp', 'cmake' },
  callback = function(ev)
    -- Uruchamia natywne podświetlanie Treesitter (pcall chroni przed błędem w trakcie pierwszej instalacji)
    pcall(vim.treesitter.start, ev.buf)
    -- Opcjonalnie: inteligentne wcięcia oparte na drzewie składni
    vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end,
})

vim.lsp.config('clangd', {
  cmd = {
    'clangd',
    '--background-index',
    '--clang-tidy',
    '--header-insertion=iwyu',
    '--completion-style=detailed',
    '--function-arg-placeholders',
    '--fallback-style=llvm',
  },
  filetypes = { 'c', 'cpp', 'objc', 'objcpp', 'cuda', 'proto' },
  root_markers = {
    '.clangd',
    '.clang-tidy',
    '.clang-format',
    'compile_commands.json',
    'compile_flags.txt',
    'configure.ac',
    '.git',
  },
  capabilities = require('blink.cmp').get_lsp_capabilities({
    offsetEncoding = { 'utf-16' },
  }),
})

vim.lsp.enable('clangd')

-- Skróty aktywne tylko w buforach z podpiętym LSP
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('UserLspConfig', { clear = true }),
  callback = function(ev)
    local function map(keys, func, desc)
      vim.keymap.set('n', keys, func, { buffer = ev.buf, silent = true, desc = 'LSP: ' .. desc })
    end

    map('gd', vim.lsp.buf.definition, 'Idź do definicji')
    map('gD', vim.lsp.buf.declaration, 'Idź do deklaracji')
    map('gi', vim.lsp.buf.implementation, 'Idź do implementacji')
    map('<leader>rn', vim.lsp.buf.rename, 'Zmień nazwę symbolu')
    map('<leader>ca', vim.lsp.buf.code_action, 'Szybkie poprawki (Code Action)')
    map('<leader>f', function()
      vim.lsp.buf.format({ async = true })
    end, 'Formatuj plik')

    -- Przełączanie źródło <-> nagłówek dla clangd (Alt + o)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client.name == 'clangd' then
      map('<A-o>', function()
        client:request('textDocument/switchSourceHeader', { uri = vim.uri_from_bufnr(ev.buf) }, function(err, result)
          if err then
            vim.notify(tostring(err), vim.log.levels.ERROR)
            return
          end
          if not result or result == '' then
            vim.notify('Nie znaleziono powiązanego pliku nagłówkowego/źródłowego', vim.log.levels.INFO)
            return
          end
          vim.cmd.edit(vim.uri_to_fname(result))
        end, ev.buf)
      end, 'Przełącz źródło/nagłówek')
    end
  end,
})

-- ============================================================================
-- 8. OGÓLNE SKRÓTY KLAWISZOWE I USPRAWNIENIA
-- ============================================================================
-- Wyczyszczenie podświetlenia wyników wyszukiwania po wciśnięciu Esc
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Wyczyść podświetlenie szukania' })

-- Wygodna obsługa błędów (zamiast Ctrl+w d)
vim.keymap.set('n', 'gl', vim.diagnostic.open_float, { desc = 'Pokaż treść błędu w linii' })
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Lista wszystkich błędów w pliku' })

-- Szybkie przełączanie między podzielonymi oknami (Ctrl + h/j/k/l)
vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Okno po lewej' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Okno poniżej' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Okno powyżej' })
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Okno po prawej' })

-- Krótkie mignięcie skopiowanego fragmentu po wciśnięciu y (yank)
vim.api.nvim_create_autocmd('TextYankPost', {
  group = vim.api.nvim_create_augroup('HighlightYank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})
