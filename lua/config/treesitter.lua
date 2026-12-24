local M = {}

-- Parsers to keep installed. FileType matches Neovim's detected filetype, not
-- the parser name or the file extension, so parsers whose names differ need an
-- explicit mapping:
-- Extension | Filetype        | Treesitter parser
-- .md       | markdown        | markdown
-- .cs       | cs              | c_sharp
-- .tsx      | typescriptreact | tsx
M.languages = { 'lua', 'vim', 'vimdoc', 'markdown', 'markdown_inline', 'bash', 'json', 'yaml',
  'c_sharp', 'rust', 'typescript', 'tsx', 'javascript' }
local filetypes = { c_sharp = 'cs', tsx = 'typescriptreact' }

-- The filetypes M.languages highlight, for an autocmd pattern.
function M.patterns()
  return vim.tbl_map(function(language) return filetypes[language] or language end, M.languages)
end

-- Starting a parser that is not on disk yet raises, which a missing parser
-- turned into an error on the first file of that type. Highlighting such a
-- buffer is this module's job once the install finishes, not the user's.
local function start(buf)
  if not pcall(vim.treesitter.start, buf) then return false end
  vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  return true
end

-- A parser in stdpath('data') shadows the one Neovim bundles. If it cannot be
-- loaded (half-written, built for another architecture), Neovim's own ftplugins
-- (markdown, help) raise on every file of that type. Load the next parser on
-- 'runtimepath' that works instead. Only shadowed languages are loaded here, so
-- a bare machine loads none.
local function skip_broken_parsers()
  for _, language in ipairs(M.languages) do
    local files = vim.api.nvim_get_runtime_file('parser/' .. language .. '.*', true)
    if #files > 1 and not pcall(vim.treesitter.language.add, language) then
      for i = 2, #files do
        if pcall(vim.treesitter.language.add, language, { path = files[i] }) then
          vim.notify(('Treesitter: %s does not load, so %s is used instead. Delete it, or reinstall the parser.')
            :format(files[1], files[i]), vim.log.levels.WARN)
          break
        end
      end
    end
  end
end

-- The install started at startup, so a blocking install waits on the work
-- already in flight instead of queuing a second pass over the same parsers.
local pending

function M.setup()
  local ok, ts = pcall(require, 'nvim-treesitter')
  if not ok then return end
  local patterns = M.patterns()
  vim.api.nvim_create_autocmd('FileType', {
    pattern = patterns,
    callback = function(ev) start(ev.buf) end,
  })
  -- Before the first file's filetype is detected: Neovim's ftplugin autocmd
  -- predates this module's, so a FileType check would come too late.
  vim.api.nvim_create_autocmd({ 'BufReadPre', 'BufNewFile' }, { once = true, callback = skip_broken_parsers })
  -- Without the parser compiler every startup would download each missing
  -- parser and fail to build it. Skip the install and say what is missing
  -- instead: Neovim's bundled parsers still highlight, the rest use regex syntax.
  if vim.fn.executable('tree-sitter') == 0 then
    local missing = vim.tbl_filter(function(language)
      return #vim.api.nvim_get_runtime_file('parser/' .. language .. '.*', false) == 0
    end, M.languages)
    if #missing > 0 then
      vim.schedule(function()
        vim.notify(('Treesitter: `tree-sitter` is not on PATH, so parsers were not installed; %s use regex '
          .. 'highlighting. Install the tree-sitter CLI, then run `nvim -l scripts/install_deps.lua parsers`.')
          :format(table.concat(missing, ', ')), vim.log.levels.INFO)
      end)
    end
    return
  end
  local wanted = {}
  for _, pattern in ipairs(patterns) do wanted[pattern] = true end
  pending = ts.install(M.languages)
  -- Highlight buffers that were opened while their parser was still compiling,
  -- rather than leaving them plain until the file is reopened.
  pending:await(vim.schedule_wrap(function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf)
        and wanted[vim.bo[buf].filetype]
        and not vim.treesitter.highlighter.active[buf]
      then
        start(buf)
      end
    end
  end))
end

-- Blocking install for scripts/install_deps.lua. Raises when a parser fails.
function M.install(timeout)
  local task = pending or require('nvim-treesitter').install(M.languages)
  if not task:wait(timeout or 600000) then
    error('not every parser installed; see the messages above', 0)
  end
end

return M
