vim.g.mapleader = " "
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.scrolloff = 8
vim.opt.signcolumn = "yes"
vim.opt.swapfile = false
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.expandtab = true
vim.opt.termguicolors = true
vim.opt.wrap = false
vim.opt.winborder = "rounded"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.confirm = true
vim.opt.timeoutlen = 300
vim.opt.undofile = true

vim.pack.add({
  { src = "https://github.com/navarasu/onedark.nvim" },
  { src = "https://github.com/omacom/aether.nvim", version = "v3" },
  { src = "https://github.com/echasnovski/mini.pick" },
  { src = "https://github.com/echasnovski/mini.icons" },
  { src = "https://github.com/echasnovski/mini.snippets" },
  { src = "https://github.com/echasnovski/mini.completion" },
  { src = "https://github.com/echasnovski/mini.extra" },
  { src = "https://github.com/neovim/nvim-lspconfig" },
  { src = "https://github.com/mason-org/mason.nvim" },
  { src = "https://github.com/christoomey/vim-tmux-navigator" },
  { src = "https://github.com/folke/which-key.nvim" },
  { src = "https://github.com/lewis6991/gitsigns.nvim" },
  { src = "https://github.com/m4xshen/hardtime.nvim" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  { src = "https://github.com/stevearc/conform.nvim" },
})

-- mini ecosystem
require "mini.pick".setup()
require "mini.icons".setup()
require "mini.snippets".setup()
require "mini.completion".setup()
require "mini.extra".setup()

-- other plugins
require "mason".setup()
require "hardtime".setup()
require "gitsigns".setup {
  signs = { change = { text = '~' }, }
}

-- treesitter
-- hcl has issues with LSP sometimes
vim.filetype.add({
  extension = { hcl = "terraform" }
})

require("nvim-treesitter").install({
  "go", "lua", "python", "bash", "yaml", "terraform", "hcl", "json",
})

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("TreesitterStart", { clear = true }),
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})

-- autoformatting
require("conform").setup({
  formatters_by_ft = {
    python = { "ruff_fix", "ruff_format" },
    go = { "goimports", "gofumpt" },
    json = { "jq" },
    hcl = { "terraform_fmt" },
    terraform = { "terraform_fmt" },
  },
  format_on_save = function(bufnr)
    local ft = vim.bo[bufnr].filetype
    if ft == "yaml" then
      return nil
    end
    return { timeout_ms = 5000, lsp_format = "fallback" }
  end,
})

-- lsp configurations
vim.lsp.enable({ "lua_ls", "basedpyright", "bashls", "yamlls", "postgres_lsp" })
vim.lsp.config("lua_ls",
  {
    settings = {
      Lua = {
        workspace = {
          library = vim.api.nvim_get_runtime_file("", true),
        }
      }
    }
  })

-- movement
vim.keymap.set('n', '<leader>u', '<C-u>zz', { desc = 'half page up and center' })
vim.keymap.set('n', '<leader>d', '<C-d>zz', { desc = 'half page down and center' })

-- file changes
vim.keymap.set('n', '<leader>o', ':update<CR> :source<CR>', { desc = 'update and source' })
vim.keymap.set('n', '<leader>w', ':write<CR>')
vim.keymap.set('n', '<leader>q', ':quit<CR>')
vim.keymap.set('n', '<leader>lf', vim.lsp.buf.format)

-- finder for files, buffers, help, lsp symbols, marks
vim.keymap.set('n', '<leader>ff', ":Pick files<CR>")
vim.keymap.set('n', '<leader>fb', ":Pick buffers<CR>")
vim.keymap.set('n', '<leader>h', ":Pick help<CR>")
vim.keymap.set('n', '<leader>fs', ":Pick lsp scope='document_symbol'<CR>", { desc = 'Pick current buffer LSP symbols' })
vim.keymap.set('n', '<leader>fS', ":Pick lsp scope='workspace_symbol'<CR>", { desc = 'Pick workspace LSP symbols' })
vim.keymap.set('n', '<leader>fm', ':Pick marks scope="buf"<CR>', { desc = 'Pick marks (current buffer)' })
vim.keymap.set('n', '<leader>fM', ':Pick marks<CR>', { desc = 'Pick marks (global)' })

-- global clipboard
vim.keymap.set({ "n", "v" }, "<leader>y", '"+y', { desc = "Yank to clipboard" })
vim.keymap.set({ "n", "v" }, "<leader>p", '"+p', { desc = "Paste from clipboard" })

-- highlight yanked text briefly
vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight selection on yank",
  group = vim.api.nvim_create_augroup("YankHighlight", { clear = true }),
  callback = function()
    vim.highlight.on_yank({ higroup = "IncSearch", timeout = 200 })
  end,
})

-- colorscheme: follow Omarchy's active theme (with live hot-reload) when present,
-- otherwise fall back to onedark
local omarchy_state_dir = vim.fn.expand("~/.local/state/omarchy/current")
local omarchy_colors_path = omarchy_state_dir .. "/theme/colors.toml"

local function parse_omarchy_colors(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok or #lines == 0 then
    return nil
  end
  local raw = {}
  for _, line in ipairs(lines) do
    local key, val = line:match('^%s*([%w_]+)%s*=%s*"([^"]+)"')
    if key and val then
      raw[key] = val
    end
  end
  if not raw.background or not raw.foreground then
    return nil
  end
  return raw, table.concat(lines, "\n")
end

local function apply_omarchy_theme()
  local raw, digest = parse_omarchy_colors(omarchy_colors_path)
  if not raw then
    return false
  end
  if _G.__omarchy_theme_digest == digest and vim.g.colors_name == "aether" then
    return true
  end
  _G.__omarchy_theme_digest = digest

  -- Disable aether.nvim's built-in LazyVim hotreload watcher (it tries to run
  -- `colorscheme <name>` from Omarchy's neovim.lua, which expects lazy plugins).
  package.loaded["aether.hotreload"] = { setup = function() end }

  local aether = require("aether")
  aether.setup({
    transparent = true,
    colors = {
      bg = raw.background,
      dark_bg = raw.dark_background or raw.background,
      darker_bg = raw.darker_background or raw.dark_background or raw.background,
      lighter_bg = raw.lighter_background or raw.selection or raw.background,

      fg = raw.foreground,
      dark_fg = raw.dark_foreground or raw.muted or raw.foreground,
      light_fg = raw.light_foreground or raw.foreground,
      bright_fg = raw.bright_foreground or raw.foreground,
      muted = raw.muted or raw.dark_foreground or raw.foreground,

      red = raw.red,
      yellow = raw.yellow,
      orange = raw.orange or raw.bright_yellow or raw.yellow,
      green = raw.green,
      cyan = raw.cyan,
      blue = raw.blue,
      magenta = raw.magenta,
      brown = raw.brown or raw.red,

      bright_red = raw.bright_red or raw.red,
      bright_yellow = raw.bright_yellow or raw.yellow,
      bright_green = raw.bright_green or raw.green,
      bright_cyan = raw.bright_cyan or raw.cyan,
      bright_blue = raw.bright_blue or raw.blue,
      bright_magenta = raw.bright_magenta or raw.magenta,

      accent = raw.accent or raw.blue,
      cursor = raw.bright_foreground or raw.foreground,
      foreground = raw.foreground,
      background = raw.background,
      selection = raw.selection,
      selection_foreground = raw.selection_foreground or raw.foreground,
      selection_background = raw.selection_background or raw.selection,
    },
  })
  vim.o.background = raw.mode == "light" and "light" or "dark"
  aether.load()
  vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "aether", modeline = false })
  vim.cmd("redraw!")
  return true
end

if apply_omarchy_theme() then
  if _G.__omarchy_theme_watcher then
    pcall(function() _G.__omarchy_theme_watcher:stop() end)
    pcall(function() _G.__omarchy_theme_watcher:close() end)
  end
  if _G.__omarchy_theme_timer then
    pcall(function() _G.__omarchy_theme_timer:stop() end)
    pcall(function() _G.__omarchy_theme_timer:close() end)
  end

  local uv = vim.uv or vim.loop
  local watcher = uv.new_fs_event()
  local timer = uv.new_timer()
  _G.__omarchy_theme_watcher = watcher
  _G.__omarchy_theme_timer = timer

  if watcher and timer then
    watcher:start(omarchy_state_dir, {}, function(_, fname)
      if fname and fname ~= "theme" and fname ~= "theme.generation" and fname ~= "theme.name" then
        return
      end
      timer:stop()
      timer:start(150, 0, vim.schedule_wrap(function()
        apply_omarchy_theme()
      end))
    end)

    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = vim.api.nvim_create_augroup("OmarchyThemeWatch", { clear = true }),
      callback = function()
        pcall(function() timer:stop(); timer:close() end)
        pcall(function() watcher:stop(); watcher:close() end)
      end,
    })
  end
else
  vim.cmd("colorscheme onedark")
end
