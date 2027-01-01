return {
  -- Discover keymaps
  {
    'folke/which-key.nvim',
    opts = true,
  },

  -- + & - in column for changed lines
  {
    'lewis6991/gitsigns.nvim',
    event = 'BufReadPost',
    dependencies = { 'nvim-lua/plenary.nvim', 'petertriho/nvim-scrollbar' },
    -- Defined here rather than in on_attach so they also work in diff buffers
    -- gitsigns never attaches to (e.g. gh-review's scratch panes and DiffBandit's
    -- panes, which map their own ]c/[c). Diff windows use the builtin ]c/[c change motions.
    keys = {
      {
        ']h',
        function()
          if vim.wo.diff then
            return ']c'
          end
          vim.schedule(function()
            local diffbandit = package.loaded.diffbandit
            if diffbandit and diffbandit.owns_buffer(vim.api.nvim_get_current_buf()) then
              vim.api.nvim_feedkeys(']c', 'm', false)
              return
            end
            require('gitsigns').next_hunk()
          end)
          return '<Ignore>'
        end,
        expr = true,
        desc = '[Git] Next hunk',
      },
      {
        '[h',
        function()
          if vim.wo.diff then
            return '[c'
          end
          vim.schedule(function()
            local diffbandit = package.loaded.diffbandit
            if diffbandit and diffbandit.owns_buffer(vim.api.nvim_get_current_buf()) then
              vim.api.nvim_feedkeys('[c', 'm', false)
              return
            end
            require('gitsigns').prev_hunk()
          end)
          return '<Ignore>'
        end,
        expr = true,
        desc = '[Git] Previous hunk',
      },
    },
    config = function()
      require('gitsigns').setup {
        trouble = true,
        preview_config = {
          -- Options passed to nvim_open_win
          style = 'minimal',
          relative = 'cursor',
          row = 0,
          col = 1,
        },
        on_attach = function()
          local gs = package.loaded.gitsigns

          -- Actions
          vim.keymap.set({ 'n', 'v' }, '<leader>hs', ':Gitsigns stage_hunk<CR>', { desc = '[Git] Stage hunk' })
          vim.keymap.set({ 'n', 'v' }, '<leader>hr', ':Gitsigns reset_hunk<CR>', { desc = '[Git] Reset hunk' })

          -- stylua: ignore start
          vim.keymap.set('n', '<leader>hS', gs.stage_buffer,              { desc = '[Git] Stage buffer' })
          vim.keymap.set('n', '<leader>hu', gs.undo_stage_hunk,           { desc = '[Git] Undo staged hunk' })
          vim.keymap.set('n', '<leader>hR', gs.reset_buffer,              { desc = '[Git] Reset buffer' })
          vim.keymap.set('n', '<leader>tb', gs.toggle_current_line_blame, { desc = '[Git] Blame current line virtual text' })
          vim.keymap.set('n', '<leader>hd', '<cmd>DiffBandit current<CR>', { desc = '[Git] Diff this' })
          -- stylua: ignore end

          vim.keymap.set(
            'n',
            '<leader>hD',
            '<cmd>DiffBandit current --base HEAD~<CR>',
            { desc = '[Git] Diff this against previous commit' }
          )
          vim.keymap.set('n', '<leader>td', gs.toggle_deleted, { desc = '[Git] Diff this against default branch' })

          -- Text object
          vim.keymap.set({ 'o', 'x' }, 'ih', ':<C-U>Gitsigns select_hunk<CR>')
        end,
      }
    end,
  },

  -- Git integration ':Gstatus' etc.
  {
    'tpope/vim-fugitive',
    cmd = {
      'Git',
      'Gvdiffsplit',
      'Gedit',
      'Gread',
      'GDelete',
      'GRemove',
      'GRename',
      'GMove',
      'Gwrite',
      'Gclog',
      'GBrowse',
    },
    dependencies = {
      'tpope/vim-rhubarb', -- :GBrowse github
      'shumphrey/fugitive-gitlab.vim', -- :GBrowse gitlab
      'CoreyKaylor/diffbandit.nvim', -- must be set up first to hook `dd` and :Git difftool
    },
    keys = function()
      local function toggle_git_status()
        local function is_git_status_buffer(buf)
          local filetype = vim.bo[buf].filetype
          local buf_name = vim.api.nvim_buf_get_name(buf)

          -- Git status buffer has filetype 'fugitive' and matches specific patterns
          if filetype == 'fugitive' then
            if string.match(buf_name, 'fugitive://.*%.git//$') then
              return true
            end
          end
          return false
        end

        -- Check if current buffer is the git status buffer
        local current_buf = vim.api.nvim_get_current_buf()

        if is_git_status_buffer(current_buf) then
          vim.cmd 'quit'
          return
        end

        -- Check if any git status buffer exists and close it
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and is_git_status_buffer(buf) then
            -- Find window with this buffer and close it
            for _, win in ipairs(vim.api.nvim_list_wins()) do
              if vim.api.nvim_win_get_buf(win) == buf then
                vim.api.nvim_win_close(win, false)
                return
              end
            end
          end
        end

        -- No git status buffer found, open git status (automatically focuses)
        vim.cmd 'Git'
      end

      return {
        -- stylua: ignore start
        { '<leader>ga', ':Git add %:p<CR><CR>',         desc = 'Git add file' },
        { '<leader>gs', toggle_git_status,              desc = 'Toggle git status' },
        { '<leader>gf', ':Git fetch<CR>',               desc = 'Git fetch' },
        { '<leader>gc', ':Git commit -v -q<CR>',        desc = 'Git commit' },
        { '<leader>gt', ':Git commit -v -q %:p<CR>',    desc = 'Git commit file' },
        { '<leader>gd', ':DiffBandit current<CR>',      desc = 'Git diff' },
        { '<leader>ge', ':Gedit<CR>',                   desc = 'Git edit' },
        { '<leader>gr', ':Gread<CR>',                   desc = 'Git read' },
        { '<leader>gw', ':Gwrite<CR>',                  desc = 'Git write' },
        { '<leader>gl', ':Gclog<CR>',                   desc = 'Git log' },
        { '<leader>go', ':Git checkout<Space>',         desc = 'Git checkout' },
        { '<leader>gb', ':GBrowse!<CR>',                desc = 'Git browse file' },
        { '<leader>gb', ":'<,'>GBrowse!<CR>",           desc = 'Git browse visual selection', mode = 'v' },
        -- stylua: ignore end

        {
          '<leader>gp',
          function()
            -- Run `:Git fetch` in the background
            vim.cmd 'Git fetch | :bd'

            -- Run `:Git reset --hard @{upstream}` in the background
            vim.cmd 'Git reset --hard @{upstream} | :bd'

            vim.notify('Git fetch and reset upstream completed!', vim.log.levels.INFO, { title = 'Fugitive' })
          end,
          desc = 'Git sync upstream',
        },
      }
    end,
    config = function()
      vim.g.fugitive_dynamic_colors = 0
      -- vim.g.github_enterprise_urls is set in .vimrc.local

      -- Stops fugitive files being left in buffer by removing all but currently visible
      vim.cmd 'autocmd BufReadPost fugitive://* set bufhidden=delete'
    end,
  },

  -- Smarter folding
  {
    'kevinhwang91/nvim-ufo',
    event = 'BufReadPost',
    dependencies = {
      'kevinhwang91/promise-async',
      'nvim-treesitter/nvim-treesitter',
    },
    init = function()
      vim.opt.foldcolumn = '1'
      vim.opt.foldlevel = 99
      vim.opt.foldlevelstart = 99
      vim.opt.foldenable = true

      vim.opt.fillchars:append 'foldopen:'
      vim.opt.fillchars:append 'foldclose:'
    end,
    config = function()
      -- Using ufo provider need remap `zR` and `zM`. If Neovim is 0.6.1, remap yourself
      vim.keymap.set('n', 'zR', require('ufo').openAllFolds)
      vim.keymap.set('n', 'zM', require('ufo').closeAllFolds)

      require('ufo').setup {
        provider_selector = function()
          return { 'treesitter', 'indent' }
        end,
      }
    end,
  },

  -- Neovim file explorer: edit your filesystem like a buffer
  {
    'stevearc/oil.nvim',
    event = 'VeryLazy',
    opts = {
      default_file_explorer = true,
      columns = {
        'icon',
        'permissions',
      },
      buf_options = {
        buflisted = true,
        bufhidden = 'hide',
      },
      use_default_keymaps = false,
      keymaps = {
        ['g?'] = 'actions.show_help',
        ['<CR>'] = 'actions.select',
        ['<C-v>'] = 'actions.select_vsplit',
        ['<C-s>'] = 'actions.select_split',
        ['<C-t>'] = 'actions.select_tab',
        ['<C-p>'] = 'actions.preview',
        ['<C-c>'] = 'actions.close',
        ['-'] = 'actions.parent',
        ['_'] = 'actions.open_cwd',
        ['`'] = 'actions.cd',
        ['~'] = 'actions.tcd',
        ['gs'] = 'actions.change_sort',
        ['gx'] = 'actions.open_external',
        ['g.'] = 'actions.toggle_hidden',
        ['g\\'] = 'actions.toggle_trash',
      },
    },
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    init = function()
      vim.keymap.set('n', '-', require('oil').open, { desc = 'Open parent directory' })
    end,
  },

  -- Highlight same words
  {
    -- TODO: Swap back to upstream RRethy/vim-illuminate when below is resolved
    -- https://github.com/RRethy/vim-illuminate/issues/247
    'UrsaDK/vim-illuminate',
    event = 'BufReadPost',
    config = function()
      require('illuminate').configure {
        delay = 200,
        filetypes_denylist = { 'bigfile' },
      }

      -- stylua: ignore start
      vim.keymap.set('n', ']]', function() require('illuminate').goto_next_reference(false) end, { desc = 'Next Reference' })
      vim.keymap.set('n', '[[', function() require('illuminate').goto_prev_reference(false) end, { desc = 'Prev Reference' })
      -- stylua: ignore end
    end,
  },

  -- persistent terminals
  {
    'akinsho/toggleterm.nvim',
    cmd = 'ToggleTerm',
    keys = { '<leader>tt' },
    config = function()
      require('toggleterm').setup {
        open_mapping = [[<leader>tt]],
        insert_mappings = false,
        shade_terminals = false,
      }

      -- Utilise tmux.nvim's bindings for changing windows
      vim.keymap.set('t', '<C-h>', [[<C-\><C-n><C-h>]])
      vim.keymap.set('t', '<C-j>', [[<C-\><C-n><C-j>]])
      vim.keymap.set('t', '<C-k>', [[<C-\><C-n><C-k>]])
      vim.keymap.set('t', '<C-l>', [[<C-\><C-n><C-l>]])
    end,
  },

  -- better diagnostics list and others
  {
    'folke/trouble.nvim',
    dependencies = 'nvim-tree/nvim-web-devicons',
    cmd = { 'TroubleToggle', 'Trouble' },
    init = function()
      -- stylua: ignore start
      vim.keymap.set('n', '<leader>xx', '<cmd>Trouble diagnostics toggle filter.buf=0<cr>',           { desc = '[Trouble] Buffer diagnostics' })
      vim.keymap.set('n', '<leader>xX', '<cmd>Trouble diagnostics toggle<cr>',                        { desc = '[Trouble] Diagnostics' })
      vim.keymap.set('n', '<leader>cl', '<cmd>Trouble lsp toggle focus=false win.position=right<cr>', { desc = '[Trouble] LSP Definitions / references / ...' })
      vim.keymap.set('n', '<leader>xL', '<cmd>Trouble loclist toggle<cr>',                            { desc = '[Trouble] Location list' })
      vim.keymap.set('n', '<leader>xQ', '<cmd>Trouble qflist toggle<cr>',                             { desc = '[Trouble] Quickfix list' })
      vim.keymap.set('n', 'grr',        '<cmd>Trouble lsp_references focus=true<cr>',                 { desc = '[Trouble] LSP references' })
      -- stylua: ignore end
    end,
    opts = {
      use_diagnostic_signs = true,
    },
  },

  -- Toggle zoom in / out individual windows
  { 'dhruvasagar/vim-zoom', keys = '<C-w>m' },

  -- Simple plugin to easily resize windows
  {
    'simeji/winresizer',
    init = function()
      vim.g.winresizer_start_key = '<leader>w'
      vim.g.winresizer_vert_resize = 2
      vim.g.winresizer_horiz_resize = 2
    end,
    cmd = {
      'WinResizerStartResize',
      'WinResizerStartMove',
      'WinResizerStartFocus',
    },
    keys = '<leader>w',
  },

  -- todo comments
  {

    'folke/todo-comments.nvim',
    cmd = { 'TodoTrouble', 'TodoTelescope' },
    event = 'BufReadPost',
    config = true,
    init = function()
      vim.keymap.set('n', ']t', require('todo-comments').jump_next, { desc = 'Next todo comment' })
      vim.keymap.set('n', '[t', require('todo-comments').jump_prev, { desc = 'Previous todo comment' })

      -- stylua: ignore start
      vim.keymap.set('n', '<leader>xt', '<cmd>TodoTrouble<cr>',                         { desc = 'Todo (Trouble)' })
      vim.keymap.set('n', '<leader>xT', '<cmd>TodoTrouble keywords=TODO,FIX,FIXME<cr>', { desc = 'Todo/Fix/Fixme (Trouble)' })
      vim.keymap.set('n', '<leader>st', '<cmd>TodoTelescope<cr>',                       { desc = 'Todo' })
      -- stylua: ignore start
    end,
  },

  {
    'folke/persistence.nvim',
    event = 'BufReadPre', -- this will only start session saving when an actual file was opened
    config = function()
      -- Prevent Persistence from saving a session for commit messages
      require('tap.utils').augroup('TapPersistence', {
        {
          events = { 'FileType' },
          pattern = { 'gitcommit', 'gitrebase' },
          callback = function()
            -- If there is only one buffer open then it's probably a commit
            -- message instance (which we don't want to save as the directories
            -- session)
            if #vim.api.nvim_list_bufs() == 1 then
              require('persistence').stop()
            end
          end,
        },
      })

      local excluded_filetypes = {
        'fugitive', -- git status with fugitive (causes errors when restored)
        'git', -- git push / fetch with fugitive and pushed into buffer with ctrl-d
        'gitcommit', -- git commit messages
        'opencode_input', -- opencode.nvim buffers
        'opencode_output', -- opencode.nvim buffers
      }

      require('persistence').setup {
        -- Close excluded filetype buffers before saving the session
        pre_save = function()
          for _, buf_hndl in ipairs(vim.api.nvim_list_bufs()) do
            -- Filter for loaded buffers
            if vim.api.nvim_buf_is_loaded(buf_hndl) then
              if
                vim.tbl_contains(excluded_filetypes, vim.api.nvim_get_option_value('filetype', { buf = buf_hndl }))
              then
                require('tap.utils').logger.info(
                  string.format(
                    '[persistence.nvim] Deleting buffer %s before saving session',
                    vim.api.nvim_buf_get_name(buf_hndl)
                  )
                )
                vim.api.nvim_buf_delete(buf_hndl, { force = true })
              end
            end
          end
        end,
      }
    end,
  },

  {
    'mbbill/undotree',
    cmd = 'UndotreeToggle',
    init = function()
      vim.keymap.set('n', '<leader>u', vim.cmd.UndotreeToggle, { desc = 'Toggle undo tree' })
    end,
  },

  {
    'luukvbaal/statuscol.nvim',
    event = 'VeryLazy',
    config = function()
      local builtin = require 'statuscol.builtin'
      require('statuscol').setup {
        relculright = true,
        segments = {
          { text = { builtin.foldfunc }, click = 'v:lua.ScFa' },
          {
            sign = { namespace = { 'diagnostic' }, maxwidth = 1, auto = true },
            click = 'v:lua.ScSa',
          },
          { text = { builtin.lnumfunc }, click = 'v:lua.ScLa' },
          {
            sign = { namespace = { 'gitsigns' }, colwidth = 1 },
            click = 'v:lua.ScSa',
          },
          {
            sign = { name = { '.*' }, maxwidth = 2, colwidth = 1, auto = true, wrap = true },
            click = 'v:lua.ScSa',
          },
        },
      }
    end,
  },

  {
    'lewis6991/hover.nvim',
    lazy = true,
    init = function()
      ---@diagnostic disable: missing-parameter
      --stylua: ignore start
      vim.keymap.set('n', 'K',      function() require('hover').open() end,             { desc = 'hover.nvim (open)' })
      vim.keymap.set('n', 'gK',     function() require('hover').enter() end,            { desc = 'hover.nvim (enter)' })
      vim.keymap.set('n', '<C-p>',  function() require('hover').switch('previous') end, { desc = 'hover.nvim (previous source)' })
      vim.keymap.set('n', '<C-n>',  function() require('hover').switch('next') end,     { desc = 'hover.nvim (next source)' })
      --stylua: ignore end
      ---@diagnostic enable: missing-parameter
    end,
    config = function()
      require('hover').config {
        providers = vim
          .iter({
            {
              module = 'hover.providers.lsp',
              name = 'LSP',
            },
            {
              module = 'hover.providers.dap',
              name = 'DAP',
            },
            {
              module = 'hover.providers.diagnostic',
              name = 'Diagnostics',
            },
            {
              module = 'hover.providers.fold_preview',
              name = 'Fold',
            },
            {
              module = 'hover.providers.man',
              name = 'man',
            },
            {
              module = 'hover.providers.dictionary',
              name = 'Diagnostics',
            },
          })
          :enumerate()
          :map(function(index, provider)
            provider.priority = 2000 - index
            return provider
          end)
          :totable(),
        preview_opts = {
          border = 'rounded',
        },
        -- Whether the contents of a currently open hover window should be moved
        -- to a :h preview-window when pressing the hover keymap.
        preview_window = false,
        title = true,
        mouse_providers = {},
      }
    end,
  },

  {
    'NvChad/nvim-colorizer.lua',
    lazy = true,
    init = function()
      -- Prevent loading of builtin colorizer commands
      vim.g.loaded_colorizer = true

      local opts = {
        RGB = true, -- #RGB hex codes
        RRGGBB = true, -- #RRGGBB hex codes
        names = false, -- "Name" codes like Blue or blue
        RRGGBBAA = false, -- #RRGGBBAA hex codes
        AARRGGBB = false, -- 0xAARRGGBB hex codes
        rgb_fn = true, -- CSS rgb() and rgba() functions
        hsl_fn = false, -- CSS hsl() and hsla() functions
        css = false, -- Enable all CSS features: rgb_fn, hsl_fn, names, RGB, RRGGBB
        css_fn = false, -- Enable all CSS *functions*: rgb_fn, hsl_fn
        -- Available modes for `mode`: foreground, background,  virtualtext
        mode = 'background', -- Set the display mode.
        -- Available methods are false / true / "normal" / "lsp" / "both"
        -- True is same as normal
        tailwind = false, -- Enable tailwind colors
        -- parsers can contain values used in |user_default_options|
        sass = { enable = false, parsers = { 'css' } }, -- Enable sass colors
        virtualtext = '■',
        -- update color values even if buffer is not focused
        -- example use: cmp_menu, cmp_docs
        always_update = false,
      }

      vim.api.nvim_create_user_command('ColorizerToggle', function()
        local colorizer = require 'colorizer'

        if colorizer.is_buffer_attached(0) then
          colorizer.detach_from_buffer(0)
          vim.notify('Disabled colorizing for buffer', vim.log.levels.INFO, { title = 'Colorizer' })
        else
          colorizer.attach_to_buffer(0, opts)
          vim.notify('Enabled colorizing for buffer', vim.log.levels.INFO, { title = 'Colorizer' })
        end
      end, { desc = 'Toggle colorizer' })
    end,
  },

  {
    'chrishrb/gx.nvim',
    keys = { { 'gx', '<cmd>Browse<cr>', mode = { 'n', 'x' } } },
    cmd = { 'Browse' },
    init = function()
      vim.g.netrw_nogx = 1 -- disable netrw gx
    end,
    dependencies = { 'nvim-lua/plenary.nvim' },
    config = true, -- default settings
    submodules = false, -- not needed, submodules are required only for tests
  },

  {
    'tanvirtin/vgit.nvim',
    lazy = true,
    dependencies = {
      'nvim-lua/plenary.nvim',
    },
    init = function()
      -- stylua: ignore start
      vim.keymap.set('n', '<leader>hp', function() require('vgit').buffer_hunk_preview() end,  { desc = '[Git] Preview hunk' })
      vim.keymap.set('n', '<leader>hb', function() require('vgit').buffer_blame_preview() end, { desc = '[Git] Blame line' })
      -- stylua: ignore end
    end,
    opts = {
      settings = {
        live_blame = {
          enabled = false,
        },
        live_gutter = {
          enabled = false,
        },
        authorship_code_lens = {
          enabled = false,
        },
        scene = {
          diff_preference = 'split',
        },
      },
    },
  },

  {
    'jellydn/hurl.nvim',
    dependencies = { 'MunifTanjim/nui.nvim' },
    ft = 'hurl',
    init = function()
      require('tap.utils').augroup('hurl.nvim', {
        {
          events = { 'BufRead', 'BufNewFile' },
          pattern = { '*.hurl' },
          callback = function()
            vim.opt_local.filetype = 'hurl'
          end,
        },
      })
    end,
    opts = {
      -- Show debugging info
      debug = false,
      -- Show notification on run
      show_notification = false,
      -- Show response in popup or split
      mode = 'split',
      -- Default formatter
      formatters = {
        json = { 'jq' },
        html = {
          'prettier',
          '--parser',
          'html',
        },
      },
    },
    config = function()
      -- stylua: ignore start
      vim.keymap.set('n', '<leader>hA', '<cmd>HurlRunner<CR>',        { desc = '[hurl] Run all requests' })
      vim.keymap.set('n', '<leader>ha', '<cmd>HurlRunnerAt<CR>',      { desc = '[hurl] Run API request' })
      vim.keymap.set('v', '<leader>h',  '<cmd>HurlRunner<CR>',        { desc = '[hurl] Run' })
      -- stylua: ignore end
    end,
  },

  {
    'm4xshen/hardtime.nvim',
    event = 'BufReadPost',
    enabled = false,
    dependencies = { 'MunifTanjim/nui.nvim', 'nvim-lua/plenary.nvim' },
    opts = function()
      return {
        max_count = 10,
        disable_mouse = false,
        disabled_filetypes = vim
          .iter({
            require('hardtime.config').config.disabled_filetypes,
            'dbout',
            'dbui',
          })
          :flatten()
          :totable(),
      }
    end,
    init = function()
      vim.api.nvim_create_user_command('HardtimeToggle', function()
        local ht = require 'hardtime'

        if ht.is_plugin_enabled then
          ht.disable()
          require('precognition').hide()
        else
          ht.enable()
          require('precognition').show()
        end
      end, { desc = 'Toggle hardtime and precognition' })
    end,
  },

  {
    'tris203/precognition.nvim',
    enabled = false,
    event = 'BufReadPost',
    opts = {
      startVisible = true,
      showBlankVirtLine = true,
      highlightColor = { link = 'Comment' },
    },
  },

  -- SQL Plugins
  {
    'kristijanhusak/vim-dadbod-ui',
    dependencies = {
      { 'tpope/vim-dadbod', lazy = true },
      {
        'kristijanhusak/vim-dadbod-completion',
        ft = { 'sql', 'mysql', 'plsql' },
        lazy = true,
      },
      'hrsh7th/nvim-cmp',
    },
    cmd = {
      'DBUI',
      'DBUIToggle',
      'DBUIAddConnection',
      'DBUIFindBuffer',
    },
    init = function()
      local data_path = vim.fn.stdpath 'data'

      vim.g.db_ui_auto_execute_table_helpers = 1
      vim.g.db_ui_save_location = data_path .. '/dadbod_ui'
      vim.g.db_ui_show_database_icon = true
      vim.g.db_ui_tmp_query_location = data_path .. '/dadbod_ui/tmp'
      vim.g.db_ui_use_nerd_fonts = true

      -- Use <leader>S to execute query
      vim.g.db_ui_execute_on_save = false
    end,
    config = function()
      require('cmp').setup.filetype({ 'sql' }, {
        sources = {
          { name = 'vim-dadbod-completion' },
          { name = 'buffer' },
        },
      })
    end,
  },

  {
    'echasnovski/mini.nvim',
    version = false,
    event = 'BufReadPost',
    config = function()
      require('mini.ai').setup()
    end,
  },

  {
    'diegoulloao/nvim-file-location',
    keys = {
      {
        '<leader>fp',
        function()
          require('nvim-file-location').copy_file_location('relative', false, false)
          print(require('nvim-file-location').get_file_location('relative', false, false))
        end,
        mode = 'n',
      },
      {
        '<leader>fp',
        function()
          require('nvim-file-location').copy_file_location('relative', true, false)
          print(require('nvim-file-location').get_file_location('relative', true, false))
        end,
        mode = 'v',
      },
    },
    config = {},
    -- TODO: Add commands
    -- init = function()
    --   vim.api.nvim_create_user_command('CopyFilePathRelative', function() ... end)
    --   vim.api.nvim_create_user_command('CopyFilePathAbsolute', function() ... end)
    --   vim.api.nvim_create_user_command('CopyFilePathWorkspace', function() ... end)
    -- end,
  },

  { 'qvalentin/helm-ls.nvim', ft = 'helm', opts = {} },

  {
    'CoreyKaylor/diffbandit.nvim',
    -- optional prebuilt diff core, falls back to pure lua without it
    build = ':DiffBandit native install',
    cmd = {
      'DiffBandit',
      -- entry point for the plugin's bin/diffbandit
      'DiffBanditLaunch',
      -- legacy names the standalone diffbandit cli calls when `E` opens nvim
      'DiffBanditGit',
      'DiffBanditGitCommit',
      'DiffBanditGitCompare',
      'DiffBanditGitCurrent',
    },
    opts = {
      -- fugitive's `dd` in the status buffer and :Git difftool open DiffBandit
      fugitive = {
        auto_open = { dd = true, difftool = true },
      },
      navigation = {
        -- keep builtin gf for opening paths under the cursor
        open_file_key = '<leader>ro',
      },
      git = {
        panel = {
          keys = { toggle_panel = '<leader>rf' },
        },
      },
    },
    config = function(_, opts)
      require('diffbandit').setup(opts)

      -- Mark DiffBandit's tab so tap.auto leaves the panes' scroll positions
      -- alone. There's no event before the panes open, so wrap the tab creation.
      local nvim_util = require 'diffbandit.util.nvim'
      local open_tab = nvim_util.open_tab
      nvim_util.open_tab = function(...)
        open_tab(...)
        vim.t.diffbandit_tab = true
      end
    end,
  },

  {
    'gh-tui-tools/gh-review.nvim',
    cmd = {
      'GHReview',
      'GHReviewClose',
      'GHReviewDiscard',
      'GHReviewFiles',
      'GHReviewStart',
      'GHReviewSubmit',
    },
    opts = {
      -- keep diff folds available but open on arrival
      fold = { enabled = true, level = 99 },
      keymaps = {
        diff = {
          -- free K for LSP hover; the right pane is the real file
          preview = false,
          -- keep builtin gf/gF for opening paths under the cursor
          toggle_files = '<leader>rf',
          goto_file = false,
        },
        files = {
          -- same toggle from the files list, freeing gf there too
          toggle_files = '<leader>rf',
        },
      },
    },
    -- gh-review has no review-start event, so hook the modules directly:
    -- files.open runs once per review, right after the merge base is
    -- resolved, and close() tears the review down. While a review is open,
    -- point gitsigns at the PR merge base so the usual gutter markers show
    -- the PR changes in every file; reset to working-tree-vs-index on close.
    config = function(_, opts)
      local gh_review = require 'gh_review'
      gh_review.setup(opts)

      local state = require 'gh_review.state'
      local files = require 'gh_review.files'

      local files_open = files.open
      files.open = function()
        local base = state.get_merge_base_oid()
        if base ~= '' then
          local ok, gitsigns = pcall(require, 'gitsigns')
          if ok then
            gitsigns.change_base(base, true, function(err)
              if err then
                vim.notify(string.format('gh-review: gitsigns base %s failed (%s)', base, err), vim.log.levels.WARN)
              end
            end)
          end
        end
        return files_open()
      end

      -- restore normal working-tree-vs-index signs once the review closes
      local review_close = gh_review.close
      gh_review.close = function()
        pcall(function()
          require('gitsigns').reset_base(true)
        end)
        return review_close()
      end
    end,
  },
}
