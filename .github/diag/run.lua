-- Temporary diagnosis for #52.
local root = vim.uv.cwd()
local mode = arg[1]
local jobs = {}
local function test(name, file, n) jobs[#jobs + 1] = { name, 'init.lua', file, n } end
if mode == 'fixed' then
  test('fixed-startup', 'tests/review_startup.lua', 8); test('fixed-reading', 'tests/review_reading.lua', 8)
elseif mode == 'lsp' then
  test('fixed-difflsp', 'tests/diffview_lsp.lua', 4); test('old-difflsp', '.old/diffview_lsp.lua', 4)
elseif mode == 'old' then
  test('old-startup', '.old/review_startup.lua', 4); test('old-reading', '.old/review_reading.lua', 4)
else
  local pre = [[
local dir = vim.fn.tempname(); vim.fn.mkdir(dir .. '/.git', 'p')
local head = dir .. '/.git/HEAD'; vim.fn.writefile({ 'x' }, head)
local h = vim.uv.new_fs_event()
local log = function(...) io.stderr:write(table.concat(vim.tbl_map(tostring, { ... }), ' ') .. '\n') end
local cb
]]
  local post = [[
h:start(head, {}, cb)
vim.defer_fn(function() vim.fn.delete(dir, 'rf'); WAIT vim.cmd('qa!') end, 200)
]]
  local cbs = {
    noop = 'cb = function(e) log("event", e) end',
    stop = 'cb = function(e) log("event", e); h:stop() end',
    restart = 'cb = function(e) log("event", e); h:stop(); vim.schedule(function() log("restart", h:start(head, {}, cb)) end) end',
    restart_sync = 'cb = function(e) log("event", e); h:stop(); log("restart", h:start(head, {}, cb)) end',
    fresh = 'cb = function(e) log("event", e); h:stop(); h:close(); vim.schedule(function() h = vim.uv.new_fs_event(); log("fresh", h:start(head, {}, cb)) end) end',
  }
  for _, k in ipairs({ 'noop', 'stop', 'restart', 'restart_sync', 'fresh' }) do
    for _, w in ipairs({ 'nowait', 'wait' }) do
      local file = (vim.fn.tempname() .. '.lua'):gsub('\\', '/')
      vim.fn.writefile(vim.split(pre .. cbs[k] .. '\n' .. post:gsub('WAIT', w == 'wait' and 'vim.wait(300);' or ''), '\n'), file)
      jobs[#jobs + 1] = { 'repro-' .. k .. '-' .. w, 'NONE', file, 3 }
    end
  end
end
local summary = {}
for _, j in ipairs(jobs) do
  local c = { ok = 0, HUNG = 0, bad = 0 }
  for i = 1, j[4] do
    local out, res = {}, nil
    local w = function(_, d) if d then out[#out + 1] = d end end
    local obj = vim.system({ vim.v.progpath, '--headless', '--cmd', 'set runtimepath^=' .. root, '-u', j[2],
      '-c', ("lua local ok, err = pcall(dofile, '%s') if not ok then io.stderr:write(err, '\\n') vim.cmd('cquit') end"):format(j[3]) },
      { cwd = root, stdout = w, stderr = w }, function(r) res = r end)
    vim.wait(mode == 'lsp' and 40000 or mode == 'repro' and 5000 or 12000, function() return res end, 20)
    local state = not res and 'HUNG' or res.code == 0 and 'ok' or 'bad'
    c[state] = c[state] + 1
    print(('%s #%d %s %s'):format(j[1], i, state, res and res.code or ''))
    if not res then pcall(function() obj:kill(9) end); vim.wait(3000, function() return res end, 20) end
    if i == 1 or state == 'bad' then print(table.concat(out)) end
  end
  summary[#summary + 1] = ('SUMMARY %-28s ok %d hung %d bad %d'):format(j[1], c.ok, c.HUNG, c.bad)
end
print('\n' .. table.concat(summary, '\n') .. '\n')
