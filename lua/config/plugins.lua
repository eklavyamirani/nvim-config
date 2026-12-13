-- Plugin management with the built-in vim.pack (Neovim 0.12+).
-- Plugins are cloned to ~/.local/share/nvim/site/pack/core/opt/<name>
-- on first launch (synchronously) and loaded automatically.
vim.pack.add({
  { src = 'https://github.com/nvim-lualine/lualine.nvim' },
  { src = 'https://github.com/nvim-tree/nvim-web-devicons' },
  { src = 'https://github.com/nvim-mini/mini.files',    version = 'stable' },
  { src = 'https://github.com/nvim-mini/mini.notify',   version = 'stable' },
  { src = 'https://github.com/catppuccin/nvim',         name = 'catppuccin' },
  { src = 'https://github.com/folke/which-key.nvim' },
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter',               version = 'main' },
  { src = 'https://github.com/mfussenegger/nvim-lint' },
  { src = 'https://github.com/windwp/nvim-autopairs' },
  { src = 'https://github.com/lewis6991/gitsigns.nvim' },
  { src = 'https://github.com/numToStr/Comment.nvim' },
  { src = 'https://github.com/catgoose/nvim-colorizer.lua' },
  { src = 'https://github.com/MeanderingProgrammer/render-markdown.nvim' },
  { src = 'https://github.com/nvim-lua/plenary.nvim' },
  { src = 'https://github.com/eklavyamirani/code-review.nvim' },
  { src = 'https://github.com/ibhagwan/fzf-lua' },
  { src = 'https://github.com/sindrets/diffview.nvim' },
  { src = 'https://github.com/sphamba/smear-cursor.nvim', version = vim.version.range('*') },
})

-- Helper for plugins whose only setup is `require('x').setup()`.
local function setup(name, opts)
  local ok, mod = pcall(require, name)
  if not ok then
    vim.notify('Failed to load ' .. name, vim.log.levels.WARN)
    return
  end
  if type(mod.setup) == 'function' then mod.setup(opts or {}) end
end

require('config.review_context').setup()
require('config.coauthor').setup()
setup('mini.files')
setup('mini.notify')
local function notification_history()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'mininotify-history' then
      vim.api.nvim_set_current_win(win)
      require('mini.notify').show_history()
      return
    end
  end
  vim.cmd.tabnew()
  require('mini.notify').show_history()
  vim.wo.wrap, vim.wo.linebreak = true, true
  vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = true, desc = 'Close notification history' })
end
vim.api.nvim_create_user_command('Notifications', notification_history, { desc = 'Open copyable notification history' })
vim.keymap.set('n', '<leader>nh', notification_history, { desc = 'Notification history' })
setup('nvim-autopairs')
setup('smear_cursor')
setup('lualine', {
  -- Coauthor thread counts, only in coauthor buffers; the rest are lualine's defaults.
  sections = { lualine_x = { require('config.coauthor').lualine, 'encoding', 'fileformat', 'filetype' } },
})
setup('which-key')
setup('colorizer')
setup('render-markdown', {
  heading = {
    sign = false,        -- no sign-column glyph
    icons = {},          -- keep raw "#", "##", "###" instead of nerd-font icons
    width = 'block',     -- don't stretch heading background across the window
    backgrounds = {},    -- no background highlight on headings
    -- Per-level border. Only h1 gets a horizontal rule above and below for a
    -- strong "major section" feel; h2-h6 stay distinguished by foreground
    -- color alone (defaults).
    border = { true, false, false, false, false, false },
    border_virtual = true,  -- render via virtual lines; don't require blank
                            -- lines around the heading in the source file.
    above = '═',
    below = '═',
  },
  code = {
    enabled = false,     -- no decoration; treesitter still syntax-highlights
                         -- the contents of fenced ```lang blocks via injection
  },
  bullet = {
    icons = { '•', '◦', '▪', '▫' },  -- plain unicode bullets per nesting level
  },
  -- dash, quote, checkbox, table all keep defaults — they're already low-key.
})
setup('code-review')
setup('fzf-lua')
setup('diffview', {
  use_icons = false,
  file_panel = {
    win_config = { width = 45, win_opts = { wrap = true, linebreak = true, breakindent = true } },
  },
  keymaps = {
    file_panel = require('config.review_route').file_panel_keymaps(),
    view = require('config.review_context').question_keymaps(),
  },
  signs = { fold_closed = '+', fold_open = '-', done = '✓' },
  view = {
    default = { winbar_info = false },
    merge_tool = { layout = 'diff3_mixed' },
  },
})
vim.keymap.set('n', '<leader>dv', '<cmd>DiffviewOpen<cr>',       { desc = 'Diffview: open (working tree)' })
vim.keymap.set('n', '<leader>dm', function()
  local out = vim.fn.systemlist({ 'git', 'symbolic-ref', '--short', 'refs/remotes/origin/HEAD' })
  local base
  if vim.v.shell_error == 0 and out[1] and out[1] ~= '' then
    base = out[1]  -- e.g. "origin/main"
  else
    for _, candidate in ipairs({ 'origin/main', 'origin/master', 'main', 'master' }) do
      vim.fn.system({ 'git', 'rev-parse', '--verify', '--quiet', candidate })
      if vim.v.shell_error == 0 then base = candidate; break end
    end
  end
  if not base then
    vim.notify('Diffview: could not resolve default branch. Run `git remote set-head origin --auto`.', vim.log.levels.ERROR)
    return
  end
  vim.cmd('DiffviewOpen ' .. base .. '...HEAD')
end, { desc = 'Diffview: review branch vs default' })
vim.keymap.set('n', '<leader>dh', '<cmd>DiffviewFileHistory %<cr>', { desc = 'Diffview: file history' })
vim.keymap.set('n', '<leader>dH', '<cmd>DiffviewFileHistory<cr>',   { desc = 'Diffview: branch history' })
vim.keymap.set('n', '<leader>dc', '<cmd>DiffviewClose<cr>',      { desc = 'Diffview: close' })
vim.keymap.set('n', '<leader>df', '<cmd>DiffviewToggleFiles<cr>', { desc = 'Diffview: toggle file panel' })

-- Treesitter highlighting + indentation using the Neovim 0.12-compatible API.
require('config.treesitter').setup()

-- Colorscheme.
pcall(vim.cmd.colorscheme, 'catppuccin')

-- gitsigns: set buffer-local hunk-navigation/staging keymaps when attached.
setup('gitsigns', {
  on_attach = function(buf)
    local gs = require('gitsigns')
    local map = function(lhs, rhs, desc)
      vim.keymap.set('n', lhs, rhs, { buffer = buf, desc = desc })
    end
    map(']c', function() gs.nav_hunk('next') end, 'Next hunk')
    map('[c', function() gs.nav_hunk('prev') end, 'Prev hunk')
    map('<leader>hp', gs.preview_hunk, 'Preview hunk')
    map('<leader>hs', gs.stage_hunk,   'Stage hunk')
    map('<leader>hr', gs.reset_hunk,   'Reset hunk')
    map('<leader>hb', function() gs.blame_line({ full = true }) end, 'Blame line')
    map('<leader>hd', gs.diffthis, 'Diff this')
  end,
})

setup('Comment', {
  padding = true,
  sticky = true,
  ignore = nil,
  toggler = {
    line = 'gcc',
    block = 'gbc',
  },
  -- opleader is for operator-pending motions, e.g. `gcap` to comment a paragraph.
  opleader = {
    line = 'gc',
    block = 'gb',
  },
  extra = {
    above = 'gcO',
    below = 'gco',
    eol = 'gcA',
  },
  mappings = {
    basic = true,
    extra = true,
  },
})

-- nvim-lint: configure linters per filetype and trigger on save / read.
local ok_lint, lint = pcall(require, 'lint')
if ok_lint then
  lint.linters_by_ft = {
    lua = { 'luacheck' },
    sh = { 'shellcheck' },
    bash = { 'shellcheck' },
  }
  if vim.fn.executable('markdownlint') == 1 then
    lint.linters_by_ft.markdown = { 'markdownlint' }
  end
  vim.api.nvim_create_autocmd({ 'BufWritePost', 'BufReadPost' }, {
    callback = function() lint.try_lint() end,
  })
end

-- fzf-lua keymaps.
local ok_fzf, fzf = pcall(require, 'fzf-lua')
if ok_fzf then
  vim.keymap.set('n', '<leader>ff', fzf.files,         { desc = 'Find files' })
  vim.keymap.set('n', '<leader>fg', fzf.live_grep,     { desc = 'Live grep' })
  vim.keymap.set('n', '<leader>fG', function()
    local name = vim.api.nvim_buf_get_name(0)
    local in_file = vim.bo.buftype == '' and name ~= ''
    fzf.live_grep({ cwd = in_file and vim.fs.dirname(name) or nil })
  end, { desc = 'Live grep (file dir)' })
  vim.keymap.set('n', '<leader>fb', fzf.buffers,       { desc = 'Buffers' })
  vim.keymap.set('n', '<leader>fh', fzf.help_tags,     { desc = 'Help tags' })
  vim.keymap.set('n', '<leader>fr', fzf.resume,        { desc = 'Resume last picker' })
  vim.keymap.set('n', '<leader>f/', fzf.lgrep_curbuf,  { desc = 'Grep current buffer' })
  vim.keymap.set('n', '<leader>f?', function()
    local dir = vim.fn.stdpath('config')
    local sheet = dir .. '/cheatsheet.md'
    fzf.grep({
      -- Every non-blank line, filtered by fzf's fuzzy matcher.
      search = '.',
      no_esc = true,
      cwd = dir,
      search_paths = { 'cheatsheet.md' },
      -- Entries are file:line:col:text; show line:col:text and match only text
      -- (--nth counts fields after --with-nth).
      fzf_opts = { ['--delimiter'] = ':', ['--with-nth'] = '2..', ['--nth'] = '3..' },
      actions = {
        -- Open in the cheatsheet's tab, like <leader>?.
        enter = function(selected, opts)
          local entry = fzf.path.entry_to_file(selected[1], opts)
          vim.cmd('tab drop ' .. vim.fn.fnameescape(sheet))
          vim.api.nvim_win_set_cursor(0, { entry.line, 0 })
        end,
      },
    })
  end, { desc = 'Search cheatsheet' })
end
