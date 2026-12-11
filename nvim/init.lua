-- =============================================================================
-- Neovim init.lua — VS Code-like Python IDE + AI-assisted coding stack
-- =============================================================================

-- Set leader before loading plugins
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Core options
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.clipboard = "unnamedplus"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.termguicolors = true
vim.opt.signcolumn = "yes"
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.scrolloff = 8
vim.opt.updatetime = 300
vim.opt.autoread = true

-- Python-friendly indentation defaults (PEP 8)
vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.smartindent = true

-- Diagnostics appearance (VS Code-style inline virtual text & rounded floats)
vim.diagnostic.config({
  virtual_text = { prefix = "●" },
  severity_sort = true,
  float = { border = "rounded", source = "if_many" },
})

-- Live file reload when AI agents (Claude Code / Antigravity) edit files on disk
local autoreload_group = vim.api.nvim_create_augroup("AgentAutoReload", { clear = true })
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI" }, {
  group = autoreload_group,
  pattern = "*",
  callback = function()
    if vim.fn.mode() ~= "c" then
      vim.cmd("silent! checktime")
    end
  end,
})
vim.api.nvim_create_autocmd("FileChangedShellPost", {
  group = autoreload_group,
  pattern = "*",
  callback = function()
    vim.notify("File changed on disk. Buffer reloaded.", vim.log.levels.INFO)
  end,
})

-- Cheat sheet popup: any Markdown file, shared with tmux's <prefix>H
local cheatsheet_path = vim.env.AGENT_TERMINAL_CHEATSHEET
  or (vim.fn.expand("~") .. "/.config/agent-terminal/cheatsheet.md")
vim.keymap.set("n", "<leader>?", function()
  vim.cmd("sview " .. vim.fn.fnameescape(cheatsheet_path))
  vim.bo.modifiable = false
end, { desc = "Cheat Sheet (read-only)" })

-- Resolve the best Python interpreter (active venv -> active conda -> miniconda3 base -> python3)
local function resolve_python()
  if vim.env.VIRTUAL_ENV and vim.fn.executable(vim.env.VIRTUAL_ENV .. "/bin/python") == 1 then
    return vim.env.VIRTUAL_ENV .. "/bin/python"
  end
  if vim.env.CONDA_PREFIX and vim.fn.executable(vim.env.CONDA_PREFIX .. "/bin/python") == 1 then
    return vim.env.CONDA_PREFIX .. "/bin/python"
  end
  local conda_base = vim.fn.expand("~/miniconda3/bin/python3")
  if vim.fn.executable(conda_base) == 1 then
    return conda_base
  end
  return "python3"
end

-- Save & Run current file in a bottom terminal split (<leader>rr)
vim.keymap.set("n", "<leader>rr", function()
  local file = vim.fn.expand("%:p")
  if file == "" then
    vim.notify("No file to run.", vim.log.levels.WARN)
    return
  end
  vim.cmd("silent! write")
  local runners = {
    python = resolve_python(),
    javascript = "node",
    sh = "bash",
    zsh = "zsh",
  }
  local runner = runners[vim.bo.filetype]
  if not runner then
    vim.notify("No runner configured for filetype: " .. vim.bo.filetype, vim.log.levels.WARN)
    return
  end
  -- Close any previous runner split so splits don't pile up
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.b[buf].is_code_runner then
      vim.api.nvim_win_close(win, true)
    end
  end
  vim.cmd("botright 14split")
  vim.cmd("terminal " .. vim.fn.shellescape(runner) .. " " .. vim.fn.shellescape(file))
  local buf = vim.api.nvim_get_current_buf()
  vim.b[buf].is_code_runner = true
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, desc = "Close Runner Output" })
end, { desc = "Run Current File" })

-- LSP keymaps attached automatically when pyright/ruff connect
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspKeymaps", { clear = true }),
  callback = function(ev)
    local opts = function(desc)
      return { buffer = ev.buf, desc = desc }
    end
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts("Go to Definition"))
    vim.keymap.set("n", "gr", "<cmd>Telescope lsp_references<cr>", opts("Find References"))
    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts("Hover Documentation"))
    vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts("Rename Symbol"))
    vim.keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts("Code Action"))
    vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, opts("Line Diagnostics"))
    vim.keymap.set("n", "[d", function()
      vim.diagnostic.jump({ count = -1, float = true })
    end, opts("Previous Diagnostic"))
    vim.keymap.set("n", "]d", function()
      vim.diagnostic.jump({ count = 1, float = true })
    end, opts("Next Diagnostic"))
  end,
})

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
    }, true, {})
  end
end
vim.opt.rtp:prepend(lazypath)

-- Plugins
require("lazy").setup({
  -- Transparent Tokyo Night theme to match WezTerm's frosted glass look
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "night",
      transparent = true,
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight")
    end,
  },

  -- VS Code-style file tree sidebar (<leader>e, and auto-opens on empty/dir launch)
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    lazy = false,
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    cmd = "Neotree",
    keys = {
      { "<leader>e", "<cmd>Neotree toggle<cr>", desc = "Toggle File Explorer" },
    },
    opts = {
      close_if_last_window = true,
      popup_border_style = "rounded",
      enable_git_status = true,
      enable_diagnostics = true,
      source_selector = {
        winbar = true,
        sources = {
          { source = "filesystem", display_name = " 󰉓 Projects  [a]File [A]Dir [?]Help " },
        },
      },
      filesystem = {
        hijack_netrw_behavior = "open_current",
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = {
          visible = false,
          hide_dotfiles = true,
          hide_gitignored = true,
          hide_by_name = {
            ".DS_Store",
            "__pycache__",
            ".pytest_cache",
            ".ruff_cache",
            ".venv",
            "node_modules",
          },
        },
      },
      window = {
        width = 34,
        mappings = {
          ["a"] = { "add", config = { show_path = "relative" } },
          ["A"] = "add_directory",
          ["d"] = "delete",
          ["r"] = "rename",
          ["c"] = "copy",
          ["m"] = "move",
          ["H"] = "toggle_hidden",
          ["?"] = "show_help",
        },
      },
    },
    init = function()
      vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
          if vim.fn.argc() == 0 then
            vim.cmd("Neotree show")
          end
        end,
      })
    end,
  },

  -- VS Code-style bottom status bar
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        theme = "tokyonight",
        component_separators = { left = "│", right = "│" },
        section_separators = "",
      },
    },
  },

  -- Git gutter indicators (+, ~, _) like VS Code
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(bufnr)
        local gs = package.loaded.gitsigns
        vim.keymap.set("n", "<leader>gp", gs.preview_hunk, { buffer = bufnr, desc = "Preview Git Hunk" })
      end,
    },
  },

  -- Subtle vertical indent guides (great for Python)
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      indent = { char = "│" },
      scope = { enabled = true },
    },
  },

  -- Auto-close quotes and brackets
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {},
  },

  -- Python LSP (pyright for types/docs/nav + ruff for lint/fixes)
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      local capabilities = require("cmp_nvim_lsp").default_capabilities()
      vim.lsp.config("*", { capabilities = capabilities })
      vim.lsp.config("pyright", {
        settings = {
          python = {
            pythonPath = resolve_python(),
            analysis = {
              autoSearchPaths = true,
              useLibraryCodeForTypes = true,
              diagnosticMode = "workspace",
            },
          },
        },
      })
      vim.lsp.enable({ "pyright", "ruff" })
    end,
  },

  -- VS Code-style autocomplete popup
  {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
    },
    config = function()
      local cmp = require("cmp")
      cmp.setup({
        window = {
          completion = cmp.config.window.bordered(),
          documentation = cmp.config.window.bordered(),
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            else
              fallback()
            end
          end, { "i", "s" }),
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp" },
          { name = "path" },
          { name = "buffer" },
        }),
      })
    end,
  },

  -- Format on save with ruff (<leader>cf to format manually)
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        desc = "Format File",
      },
    },
    opts = {
      formatters_by_ft = {
        python = { "ruff_organize_imports", "ruff_format" },
      },
      format_on_save = {
        timeout_ms = 1000,
        lsp_format = "fallback",
      },
    },
  },

  -- Seamless Ctrl-h/j/k/l navigation across Neovim splits & tmux panes
  {
    "christoomey/vim-tmux-navigator",
    cmd = {
      "TmuxNavigateLeft",
      "TmuxNavigateDown",
      "TmuxNavigateUp",
      "TmuxNavigateRight",
      "TmuxNavigatePrevious",
    },
    keys = {
      { "<C-h>", "<cmd><C-U>TmuxNavigateLeft<cr>", desc = "Navigate Left (tmux/nvim)" },
      { "<C-j>", "<cmd><C-U>TmuxNavigateDown<cr>", desc = "Navigate Down (tmux/nvim)" },
      { "<C-k>", "<cmd><C-U>TmuxNavigateUp<cr>", desc = "Navigate Up (tmux/nvim)" },
      { "<C-l>", "<cmd><C-U>TmuxNavigateRight<cr>", desc = "Navigate Right (tmux/nvim)" },
      { "<C-\\>", "<cmd><C-U>TmuxNavigatePrevious<cr>", desc = "Navigate Previous (tmux/nvim)" },
    },
  },

  -- Multi-file git diff & AI refactor review
  {
    "sindrets/diffview.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    keys = {
      { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Open Diffview (Git Diff)" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close Diffview" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File Git History" },
    },
  },

  -- Keymap hints popup with group labels (press <Space> and wait)
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "modern",
      spec = {
        { "<leader>c", group = "Code / LSP" },
        { "<leader>e", desc = "Toggle File Explorer" },
        { "<leader>f", group = "Find" },
        { "<leader>g", group = "Git / Diffview" },
        { "<leader>r", group = "Run / Refactor" },
        { "<leader>?", desc = "Cheat Sheet" },
      },
    },
  },

  -- Fuzzy finder (uses ripgrep & fd)
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope",
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find Files" },
      { "<leader>fg", "<cmd>Telescope live_grep<cr>", desc = "Live Grep" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Find Buffers" },
      { "<leader>fs", "<cmd>Telescope lsp_document_symbols<cr>", desc = "Document Symbols" },
    },
  },

  -- CodeRabbit AI code review (wraps the coderabbit CLI)
  {
    "smnatale/coderabbit.nvim",
    cmd = { "CodeRabbitReview", "CodeRabbitStop", "CodeRabbitClear", "CodeRabbitShow" },
    keys = {
      { "<leader>cr", "<cmd>CodeRabbitReview<cr>", desc = "CodeRabbit Review" },
      { "<leader>cx", "<cmd>CodeRabbitClear<cr>", desc = "CodeRabbit Clear" },
    },
    opts = {
      cli = {
        binary = "coderabbit",
      },
    },
  },

  -- Insert fake/mock data into buffers (:Faker)
  {
    "tehdb/nvim-faker",
    cmd = { "Faker" },
    keys = {
      { "<leader>fk", "<cmd>Faker<cr>", desc = "Insert Fake Data (Faker)" },
    },
    opts = {},
  },
}, {
  checker = { enabled = false },
  change_detection = { notify = false },
})
