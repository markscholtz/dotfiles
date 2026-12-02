-- Build hooks — must be registered before vim.pack.add() to fire on first install.
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name = ev.data.spec.name
    local kind = ev.data.kind
    if kind ~= "install" and kind ~= "update" then
      return
    end

    if name == "telescope-fzf-native.nvim" then
      vim.system({ "make" }, { cwd = ev.data.path }):wait()
    end

    if name == "nvim-treesitter" then
      if not ev.data.active then
        vim.cmd.packadd("nvim-treesitter")
      end
      vim.cmd("TSUpdate")
    end
  end,
})

-- Install plugins.
vim.pack.add({
  -- Colorscheme
  "https://github.com/folke/tokyonight.nvim",

  -- Tpope essentials
  "https://github.com/tpope/vim-repeat",
  "https://github.com/tpope/vim-unimpaired",
  "https://github.com/tpope/vim-vinegar",
  "https://github.com/tpope/vim-dispatch",
  "https://github.com/tpope/vim-obsession",
  "https://github.com/tpope/vim-endwise",
  "https://github.com/tpope/vim-fugitive",
  "https://github.com/tpope/vim-rhubarb",

  -- Text alignment
  "https://github.com/godlygeek/tabular",

  -- Editing
  "https://github.com/kylechui/nvim-surround",
  "https://github.com/numToStr/Comment.nvim",
  "https://github.com/folke/zen-mode.nvim",

  -- Treesitter
  "https://github.com/nvim-treesitter/nvim-treesitter",

  -- Telescope
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/nvim-telescope/telescope.nvim",
  "https://github.com/nvim-telescope/telescope-fzf-native.nvim",

  -- Statusline
  "https://github.com/nvim-lualine/lualine.nvim",

  -- LSP
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/williamboman/mason.nvim",
  "https://github.com/williamboman/mason-lspconfig.nvim",

  -- Ruby
  "https://github.com/markscholtz/vim-folding-rspec",

  -- Formatting
  "https://github.com/stevearc/conform.nvim",
})

-- Colorscheme (before lualine so theme auto-detection works).
require("tokyonight").setup({
  style = "moon",
  on_highlights = function(hl, c)
    -- Gutter line numbers (high contrast without changing global fg_gutter / lualine)
    hl.LineNr = { fg = c.dark5 }
    hl.LineNrAbove = { fg = c.dark5 }
    hl.LineNrBelow = { fg = c.dark5 }

    -- Window titles (winbar)
    hl.WinBar = { fg = c.fg, bold = true }
    hl.WinBarNC = { fg = c.fg_dark }

    -- Unfocused tabs in tabline (brightened from fg_gutter to fg_dark)
    hl.TabLine = { fg = c.fg_dark, bg = c.bg_statusline }

    -- Inline code backticks (teal from moon palette, no background box)
    hl["@markup.raw.markdown_inline"] = { fg = c.teal, bg = "NONE" }
    hl.markdownCode = { fg = c.teal, bg = "NONE" }

    -- Level 4 markdown headings (cyan to avoid clashing with teal backticks)
    hl["@markup.heading.4.markdown"] = {
      fg = c.cyan,
      bold = true,
      bg = require("tokyonight.util").blend_bg(c.cyan, 0.1),
    }
  end,
})
vim.cmd.colorscheme("tokyonight-moon")

-- Distinct LSP & symbol reference highlights for symbol-under-cursor highlighting.
vim.api.nvim_set_hl(0, "LspReferenceText", { underline = true, bg = "#3b4261" })
vim.api.nvim_set_hl(0, "LspReferenceRead", { underline = true, bg = "#3b4261" })
vim.api.nvim_set_hl(0, "LspReferenceWrite", { underline = true, bold = true, bg = "#3b4261" })

-- Treesitter (install parsers — highlighting enabled via FileType autocmd below).
require("nvim-treesitter").install({
  "angular", "bash", "css", "go", "html", "java", "javascript", "json", "kotlin",
  "lua", "markdown", "markdown_inline", "proto", "python", "ruby", "tsx",
  "typescript", "vim", "vimdoc", "yaml",
})

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter_start", { clear = true }),
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf)
  end,
})

-- Telescope
local telescope = require("telescope")
telescope.setup({})
telescope.load_extension("fzf")

local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Find files" })
vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fl", builtin.current_buffer_fuzzy_find, { desc = "Buffer lines" })
vim.keymap.set("n", "<leader>fr", builtin.live_grep, { desc = "Live grep" })
vim.keymap.set("n", "<leader>fh", builtin.command_history, { desc = "Command history" })
vim.keymap.set("n", "<leader>fw", function()
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  local wins = vim.api.nvim_list_wins()
  local entries = {}
  for _, win in ipairs(wins) do
    local buf = vim.api.nvim_win_get_buf(win)
    local name = vim.api.nvim_buf_get_name(buf)
    if name == "" then name = "[No Name]" end
    local tab = vim.api.nvim_win_get_tabpage(win)
    table.insert(entries, {
      win = win,
      bufnr = buf,
      filename = name,
      display = string.format("Tab %d: %s", vim.api.nvim_tabpage_get_number(tab), vim.fn.fnamemodify(name, ":~:.")),
    })
  end

  pickers.new({}, {
    prompt_title = "Windows",
    finder = finders.new_table({
      results = entries,
      entry_maker = function(entry)
        return {
          value = entry.win,
          display = entry.display,
          ordinal = entry.display,
          bufnr = entry.bufnr,
          filename = entry.filename,
        }
      end,
    }),
    previewer = conf.grep_previewer({}),
    sorter = conf.generic_sorter({}),
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        actions.close(prompt_bufnr)
        local selection = action_state.get_selected_entry()
        if selection then
          vim.api.nvim_set_current_win(selection.value)
        end
      end)
      return true
    end,
  }):find()
end, { desc = "Windows" })

-- Lualine (showmode disabled since lualine shows mode in section_a).
require("lualine").setup({
  options = {
    theme = "auto",
  },
})
vim.opt.showmode = false

-- nvim-surround
require("nvim-surround").setup({})

-- Comment.nvim
require("Comment").setup({})

-- LSP (mason must be set up before mason-lspconfig).
require("mason").setup()
require("mason-lspconfig").setup({
  ensure_installed = { "lua_ls", "ts_ls", "ruby_lsp" },
})

-- Use vim.lsp.config (nvim 0.11+) instead of deprecated require('lspconfig').
-- nvim-lspconfig provides default server configs via its lsp/ directory.
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      diagnostics = { globals = { "vim" } },
    },
  },
})

vim.lsp.enable({ "lua_ls", "ts_ls", "ruby_lsp" })

-- LSP keymaps & buffer settings (gd only — grn/gra/grr/K are nvim 0.11+ defaults).
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_attach_common", { clear = false }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)

    vim.keymap.set("n", "gd", vim.lsp.buf.definition, {
      buffer = ev.buf,
      desc = "Go to definition",
    })

    if client and client:supports_method("textDocument/foldingRange", ev.buf) then
      vim.wo[0][0].foldmethod = "expr"
      vim.wo[0][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
    end
  end,
})

-- Formatting (conform.nvim).
require("conform").setup({
  formatters_by_ft = {
    markdown = { "prettierd", "prettier", stop_after_first = true },
  },
  format_on_save = {
    timeout_ms = 2000,
    lsp_format = "never",
  },
})

vim.keymap.set("n", "<leader>zb", function()
  require("conform").format({ lsp_format = "fallback" })
end, { desc = "Format buffer" })

-- Zen mode (distraction-free editing).
require("zen-mode").setup({
  window = {
    backdrop = 0.95,
    width = 85,
    height = 1,
    options = {
      signcolumn = "no",
      number = false,
      relativenumber = false,
      cursorline = false,
      cursorcolumn = false,
      foldcolumn = "0",
      list = false,
      wrap = true,
      linebreak = true,
      breakindent = true,
    },
  },
  plugins = {
    options = {
      enabled = true,
      ruler = false,
      showcmd = false,
      laststatus = 0,
    },
    twilight = { enabled = false },
    gitsigns = { enabled = false },
    tmux = { enabled = true },
  },
})

vim.keymap.set("n", "<leader>zm", "<cmd>ZenMode<CR>", { desc = "Toggle Zen Mode" })

vim.api.nvim_create_user_command("Zen", function(opts)
  local width = tonumber(opts.args)
  if width and width > 0 then
    require("zen-mode").toggle({ window = { width = width } })
  else
    require("zen-mode").toggle()
  end
end, { nargs = "?", desc = "Toggle Zen Mode with optional width" })
