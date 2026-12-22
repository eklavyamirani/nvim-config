-- Temporary diagnosis for #52.
local root = vim.uv.cwd()
local src = table.concat(vim.fn.readfile('tests/review_startup.lua'), '\n')
local probe = [[
  local function show(tag)
    local t = {}
    vim.uv.walk(function(h)
      local k = h:get_type()
      local p = (k == 'fs_event' or k == 'fs_poll') and h:getpath() or ''
      t[#t + 1] = k .. (h:is_active() and '+' or '-') .. (h:is_closing() and 'x' or '') .. (p and p ~= '' and ('<' .. p .. '>') or '')
    end)
    table.sort(t); io.stderr:write('\n[' .. tag .. '] ' .. table.concat(t, ' ') .. '\n')
  end
  show('before')
]]
local tail = [[
  show('after')
  for _, e in ipairs({ 'QuitPre', 'ExitPre', 'VimLeavePre', 'VimLeave' }) do
    vim.api.nvim_create_autocmd(e, { callback = function() io.stderr:write('[' .. e .. ']\n') end })
  end
]]
local del = "  vim.fn.delete(root, 'rf')"
local function sub(s, a, b) local i, j = s:find(a, 1, true); assert(i, a); return s:sub(1, i - 1) .. b .. s:sub(j + 1) end
local variants = {
  { 'orig', src },
  { 'delete', sub(src, del, probe .. "\n  io.stderr:write('delete=' .. vim.fn.delete(root, 'rf') .. '\\n')\n" .. tail) },
  { 'nodelete', sub(src, del, probe .. tail) },
  { 'detach-delete', sub(src, del, "pcall(function() require('gitsigns').detach_all() end)\n" .. probe .. "\n  io.stderr:write('delete=' .. vim.fn.delete(root, 'rf') .. '\\n')\n" .. tail) },
}
local summary = {}
for _, v in ipairs(variants) do
  local file = (vim.fn.tempname() .. '.lua'):gsub('\\', '/')
  vim.fn.writefile(vim.split(v[2], '\n'), file)
  local hung, dumped = 0, false
  local n = 5
  for i = 1, n do
    local out, res = {}, nil
    local w = function(_, d) if d then out[#out + 1] = d end end
    local t0 = vim.uv.hrtime()
    local obj = vim.system({ vim.v.progpath, '--headless', '--cmd', 'set runtimepath^=' .. root, '-u', 'init.lua',
      '-c', ("lua local ok, err = pcall(dofile, '%s') if not ok then io.stderr:write(err, '\\n') vim.cmd('cquit') end"):format(file) },
      { cwd = root, stdout = w, stderr = w }, function(r) res = r end)
    vim.wait(10000, function() return res end, 20)
    local state = res and ('exit ' .. res.code) or 'HUNG'
    if not res then
      hung = hung + 1
      if not dumped then
        dumped = true
        local r = vim.system({ 'pwsh', '-NoProfile', '-File', '.github/diag/inspect.ps1', tostring(obj.pid) }, { text = true }):wait(90000)
        print(r.stdout, r.stderr)
      end
      pcall(function() obj:kill(9) end)
      vim.wait(3000, function() return res end, 20)
      if not res then state = state .. ' (pipes still open after kill)' end
    end
    print(('%s #%d %s %.1fs'):format(v[1], i, state, (vim.uv.hrtime() - t0) / 1e9))
    if i == 1 or (state ~= 'exit 0') then print(table.concat(out)) end
  end
  summary[#summary + 1] = ('SUMMARY %-14s hung %d/%d'):format(v[1], hung, n)
end
print('\n' .. table.concat(summary, '\n') .. '\n')
