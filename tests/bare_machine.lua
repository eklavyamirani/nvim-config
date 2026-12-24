-- Loaded with the real init.lua. Starts the configuration again in a child
-- Neovim that sees a machine with none of the development tooling: only git
-- (vim.pack needs it) on PATH, and a fresh data directory holding the plugins
-- but no language servers and only broken parsers, which shadow the ones
-- Neovim bundles. Opening and drawing a file of every configured language there
-- must raise no error; notices and warnings are fine.
local windows = vim.fn.has('win32') == 1
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, 'S').source:sub(2))))
local samples = {
  ['sample.py'] = 'x: int = 1', ['sample.json'] = '{"a": 1}', ['sample.ts'] = 'const x: number = 1;',
  ['sample.tsx'] = 'export const A = () => <div />;', ['sample.js'] = 'const x = 1;',
  ['sample.rs'] = 'fn main() {}', ['sample.cs'] = 'class A {}',
  ['sample.md'] = '# Title\n\n- *item* `code` [link](x)\n\n| a | b |\n|---|---|\n| 1 | 2 |\n\n```lua\nlocal x = 1\n```\n\n```json\n{}\n```',
  ['sample.sh'] = 'echo hi', ['sample.yaml'] = 'a: 1', ['sample.lua'] = 'local x = 1',
}
-- Not shared objects: like a half-written or wrong-architecture install.
local broken_parsers = { 'markdown.so', 'markdown_inline.so' }
local tools = { 'tree-sitter', 'cargo', 'npm', 'node', 'dotnet', 'python3', 'coauthor', 'markdownlint' }

local function child()
  local failures, notices = {}, {}
  local notify = vim.notify
  vim.notify = function(message, level, opts)
    table.insert(notices, message)
    if level == vim.log.levels.ERROR then table.insert(failures, 'error notification: ' .. message) end
    return notify(message, level, opts)
  end
  -- A tool left on PATH, or a server or parser in the data directory, would
  -- make this test pass without exercising the bare machine.
  for _, tool in ipairs(tools) do
    if vim.fn.executable(tool) == 1 then table.insert(failures, 'test setup leaks ' .. tool) end
  end
  for name in pairs(require('config.lsp_servers').servers) do
    if vim.fn.executable(require('config.lsp_servers').executable(name)) == 1 then
      table.insert(failures, 'test setup leaks the ' .. name .. ' server')
    end
  end
  for name in vim.fs.dir(vim.fn.stdpath('data') .. '/site/parser') do
    if not vim.list_contains(broken_parsers, name) then table.insert(failures, 'test setup leaks the parser ' .. name) end
  end

  local dir = vim.env.BARE_MACHINE_FILES
  local markdown
  for name, text in pairs(samples) do
    vim.fn.writefile(vim.split(text, '\n'), dir .. '/' .. name)
    local ok, err = pcall(vim.cmd.edit, vim.fn.fnameescape(dir .. '/' .. name))
    if not ok then table.insert(failures, ('opening %s raised: %s'):format(name, err)) end
    -- Highlighting and render-markdown run while drawing, which a headless
    -- Neovim only does when asked.
    ok, err = pcall(vim.cmd, 'redraw!')
    if not ok then table.insert(failures, ('drawing %s raised: %s'):format(name, err)) end
    if name == 'sample.md' then markdown = vim.api.nvim_get_current_buf() end
  end
  -- Let scheduled notices, LSP activation and autocmds run.
  vim.wait(2000, function() return false end)

  local messages = vim.api.nvim_exec2('messages', { output = true }).output
  for line in messages:gmatch('[^\n]+') do
    if line:find('E%d+:') or line:find('Error') or line:find('stack traceback') then
      table.insert(failures, 'error message: ' .. line)
    end
  end
  if not vim.iter(notices):any(function(m) return m:find('`tree-sitter` is not on PATH', 1, true) end) then
    table.insert(failures, 'no notice that parsers were skipped')
  end
  if not vim.treesitter.highlighter.active[markdown] then
    table.insert(failures, 'markdown did not fall back to the bundled parser')
  end
  if not vim.iter(notices):any(function(m) return m:find('markdown.so does not load', 1, true) end) then
    table.insert(failures, 'no warning naming the broken markdown parser')
  end
  if #failures > 0 then
    io.stderr:write(table.concat(failures, '\n') .. '\n')
    vim.cmd('cquit')
  end
  vim.cmd('qa!')
end

if vim.env.BARE_MACHINE_FILES then return child() end

local ok, err = xpcall(function()
  local temp = vim.fn.tempname()
  local function dir(path) vim.fn.mkdir(path, 'p') return path end
  -- Neovim appends -data to the app name on Windows.
  local data = dir(temp .. '/data/' .. (windows and 'nvim-data' or 'nvim') .. '/site')
  local plugins = vim.fn.stdpath('data') .. '/site/pack'
  assert(vim.uv.fs_stat(plugins), 'no installed plugins to share with the bare machine')
  -- A junction needs no elevation on Windows, unlike a symlink.
  assert(vim.uv.fs_symlink(plugins, data .. '/pack', { junction = true }))
  dir(data .. '/parser')
  for _, name in ipairs(broken_parsers) do vim.fn.writefile({ 'not a shared object' }, data .. '/parser/' .. name) end

  -- Only git on PATH. On Windows Git's cmd directory holds nothing else; elsewhere
  -- git's own directory (/usr/bin, Homebrew's bin) holds other tools, so link git alone.
  local git = vim.fn.exepath('git')
  assert(git ~= '', 'git is not on PATH')
  local bin = vim.fs.dirname(git)
  if not windows then
    bin = dir(temp .. '/bin')
    assert(vim.uv.fs_symlink(git, bin .. '/git'))
  end

  local env = vim.fn.environ()
  env.PATH = bin
  env.XDG_DATA_HOME = temp .. '/data'
  env.XDG_STATE_HOME = dir(temp .. '/state')
  env.XDG_CACHE_HOME = dir(temp .. '/cache')
  env.BARE_MACHINE_FILES = dir(temp .. '/files')
  local result = vim.system({
    vim.v.progpath, '--headless', '--cmd', 'set runtimepath^=' .. root, '-u', root .. '/init.lua',
    '-c', ("lua local ok, err = pcall(dofile, '%s') if not ok then io.stderr:write(err, '\\n') vim.cmd('cquit') end")
      :format(vim.fs.normalize(root .. '/tests/bare_machine.lua')),
  }, { cwd = root, env = env, clear_env = true, text = true }):wait(180000)
  -- Remove the link before the tree, so deleting can never reach the real plugins.
  vim.uv.fs_unlink(data .. '/pack')
  vim.fn.delete(temp, 'rf')
  local output = (result.stdout or '') .. (result.stderr or '')
  assert(result.code == 0 and result.signal == 0,
    ('bare-machine startup failed (exit %d):\n%s'):format(result.code, output))
  for line in output:gmatch('[^\n]+') do
    assert(not (line:find('E%d+:') or line:find('Error') or line:find('stack traceback')),
      'bare-machine startup printed an error: ' .. line)
  end
end, debug.traceback)
if not ok then print(err); vim.cmd('cquit') end
print('PASS: without tooling, and with broken parsers shadowing the bundled ones, every configured language opens and draws without errors.')
vim.cmd('qa!')
