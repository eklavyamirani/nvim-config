-- Coauthor threads on characters: charwise comments, finding the thread at the
-- cursor, highlighting, edits and :w, an agent round, and charwise re-anchoring.
local api = vim.api
local H = dofile('tests/coauthor_setup.lua')
local coauthor, idle, answer, cli, marks = H.coauthor, H.idle, H.answer, H.cli, H.marks

local function keys(text) api.nvim_feedkeys(api.nvim_replace_termcodes(text, true, false, true), 'x', false) end
local function same(actual, expected) assert(vim.deep_equal(actual, expected), vim.inspect(actual)) end

local path = H.doc('notes.md', { '# Notes', 'It takes two weeks — né à Paris.', 'We start Monday.', '', 'End.' })
vim.cmd.edit(path)
local buf = api.nvim_get_current_buf()
idle()

local function comment(select, text)
  answer(text)
  vim.cmd('normal! ' .. select)
  coauthor.comment('visual')
  idle()
  assert(api.nvim_get_mode().mode == 'n', 'still in visual mode')
  local threads = cli('list', path).threads
  return threads[#threads]
end

-- 1. A charwise selection anchors to its characters, multibyte ones included.
local t1 = comment('2G09lvee', 'give phases')
same({ t1.anchor, t1.lines, t1.cols }, { { 'two weeks' }, { 2, 2 }, { 10, 18 } })
assert(H.prompts[#H.prompts] == 'Comment on lines 2-2, cols 10-18: ', H.prompts[#H.prompts])
same(marks(buf).t1.cols, { 10, 18 })
assert(marks(buf).t1.text_hl == 'CoauthorAwaitingAi', 'the selected text is not coloured')
local t2 = comment('2G0fnve', 'accent')
same(t2.anchor, { 'né' })
-- Backwards and across lines; up to an empty line.
local t3 = comment('3G09lv2G$bb', 'both')
same(t3.anchor, { 'Paris.', 'We start M' })
local t4 = comment('3G09lvj', 'to the end')
same({ t4.anchor, t4.lines, t4.cols }, { { 'Monday.', '' }, { 3, 4 }, { 10, 0 } })
-- Whole lines stay a line thread, however they were selected.
for _, select in ipairs({ '5GV', '5G0v$', '5G0vg_', '4Gv', '5G0\22l' }) do
  local thread = comment(select, 'line')
  assert(thread.cols == vim.NIL, select .. ': ' .. vim.inspect(thread.cols))
  assert(marks(buf)[thread.id].text_hl == nil, 'a line thread recolours its text')
  cli('resolve', path, thread.id)
end
cli('resolve', path, 't3')
cli('resolve', path, 't4')
coauthor.refresh(buf)
idle()

-- 2. The characters under the cursor pick the thread, else the nearest ones on the line.
local function at(row, col) return (coauthor.thread_at(buf, row, col) or {}).id end
same({ at(2, 9), at(2, 17), at(2, 25), at(2, 0), at(2, 31), at(3, 0) }, { 't1', 't1', 't2', 't1', 't2', nil })
-- A line thread wins over characters the cursor is not on.
local line = comment('2GV', 'whole line')
same({ at(2, 9), at(2, 0) }, { 't1', line.id })
cli('resolve', path, line.id)
coauthor.refresh(buf)
idle()

-- 3. ]n / [n stop at each selection on a line.
api.nvim_win_set_cursor(0, { 1, 0 })
keys(']n')
same(api.nvim_win_get_cursor(0), { 2, 9 })
keys(']n')
same(api.nvim_win_get_cursor(0), { 2, t2.cols[1] - 1 })
keys('[n')
same(api.nvim_win_get_cursor(0), { 2, 9 })
same(vim.tbl_map(function(item) return item.col end, coauthor.quickfix_items(buf)), { 10, t2.cols[1] })
assert(coauthor.render(buf, 2, nil, 9)[1] == '## t1 · lines 2-2, cols 10-18 · awaiting ai')
assert(coauthor.render(buf, 2, nil, 9)[2] == '> two weeks')

-- 4. Edits before and inside the selection move it; :w saves it.
api.nvim_buf_set_text(buf, 1, 0, 1, 2, { 'Rollout' })
api.nvim_buf_set_text(buf, 1, 18, 1, 18, { 'full ' })
vim.cmd('silent write')
idle()
local state = cli('list', path)
same({ H.thread(state, 't1').anchor, H.thread(state, 't1').cols }, { { 'two full weeks' }, { 15, 28 } })
same(H.thread(state, 't2').anchor, { 'né' })
-- A thread whose characters are deleted needs an anchor, though its line is still there.
vim.cmd('let &undolevels = &undolevels') -- Starts a new undo step.
vim.cmd('normal! 2G0fnde')
same(vim.tbl_map(function(thread) return thread.id end, coauthor.orphans(buf)), { 't2' })
vim.cmd('silent undo')
same(coauthor.orphans(buf), {})
vim.cmd('silent write')
idle()

-- 5. An agent moves the line (found again) or edits around the selection (drifted; `a` accepts).
local text = vim.fn.getline(2)
vim.fn.writefile({ '# Notes', 'New.', text, 'We start Monday.' }, path)
cli('done', path)
vim.cmd('silent edit!')
idle()
same({ marks(buf).t1.first, marks(buf).t1.cols }, { 3, { 15, 28 } })
vim.fn.writefile({ '# Notes', 'New.', 'Now: ' .. text, 'We start Monday.' }, path)
cli('done', path)
vim.cmd('silent edit!')
idle()
same(marks(buf).t1.cols, { 20, 33 })
local drifted = coauthor.docs[buf].by_id.t1
assert(drifted.state == 'drifted', vim.inspect(drifted))
coauthor.accept(buf, drifted)
idle()
local accepted = H.thread(cli('list', path), 't1')
same({ accepted.state, accepted.cols, accepted.was }, { 'anchored', { 20, 33 }, vim.NIL })

-- 6. Re-anchoring starts from the current characters; adjusting keeps them charwise.
coauthor.start_reanchor(buf, coauthor.docs[buf].by_id.t1)
assert(api.nvim_get_mode().mode == 'v' and vim.fn.col('v') == 20 and vim.fn.col('.') == 33)
keys('b<CR>')
idle()
local moved = H.thread(cli('list', path), 't1')
same({ moved.anchor, moved.was }, { { 'two full w' }, { 'two full weeks' } })
same(marks(buf).t1.cols, moved.cols)
coauthor.pick = function(items, _, on_choice) on_choice(items[1]) end
vim.cmd('normal! 4G0wve')
coauthor.reanchor_selection()
idle()
local reanchored = coauthor.reanchor_candidates(buf)
local found = vim.tbl_filter(function(item) return item.text:find('lines 4-4, cols 4-8: start', 1, true) end, reanchored)
assert(#found == 1, vim.inspect(vim.tbl_map(function(item) return item.text end, reanchored)))

H.finish('PASS: coauthor threads on characters: charwise comments, cursor lookup, ]n/[n, edits, drift within an edited line and re-anchoring.')
