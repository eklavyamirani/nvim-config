# Cheatsheet
---

## LSP Completion (Insert mode)

Python, C#, Rust, TypeScript, JavaScript, and JSON suggestions appear automatically on
server-advertised trigger characters, such as `.`, when the language server is
attached.

| Key | Action |
| --- | --- |
| `<C-x><C-o>` (Ctrl-x, then Ctrl-o) | Manually request LSP completion |
| `<C-n>` / `<C-p>` with the menu open | Next / previous suggestion |
| `<C-y>` / `<C-e>` with the menu open | Accept / dismiss suggestion |

---

## LSP Navigation (Normal mode)

Neovim's native defaults, available in any buffer with an attached server. The
`gr*` prefix is mnemonic for "goto/refactor".

| Key | Action |
| --- | --- |
| `K` | Hover docs — the fastest way to ask "what type is this?" |
| `grn` | Rename symbol across every file |
| `grr` | Find all references |
| `gra` | Code action (auto-import, fix-all) |
| `gri` | Go to implementation |
| `gO` | Document symbol outline |

`K` and `grn` are the two that change how a project feels: `grn` on a type name
refactors the SYNC-3 wire protocol without grepping.

---

## LSP Diagnostics

The message for the diagnostic under the cursor appears inline, on its own line
below, in every buffer with an attached server. Nothing is rendered on the other
lines, and there are no sign-column glyphs.

| Key | Action |
| --- | --- |
| `<leader>ld` | Diagnostic details in a float |
| `]d` / `[d` | Next / previous diagnostic |
| `]D` / `[D` | Last / first diagnostic in the buffer |

| Command | Action |
| --- | --- |
| `:DiagnosticLines` | Cycle inline text: cursor line → whole buffer → off |

Cycle to **whole buffer** to see every message at once when triaging a broken
file — it reflows the buffer as you type, which is why it is not the default.
Cycle to **off** for a clean read; the underline, `<leader>ld`, and `]d` still
work. The setting is session-wide, not per-buffer.

---

## Vim External Filters (`!`)

**Usage:** Highlight text in Visual Mode, type `!`, then the command.
*Vim will automatically prepend `:'<,'>` (the range).*

| Command | Action |
| --- | --- |
| `!sort` | Sort lines alphabetically |
| `!sort -u` | Sort and remove duplicates (Unique) |
| `!nl` | Number every line |
| `!column -t` | Align text into a clean table |
| `!jq .` | Prettify/Format JSON |
| `!tr '[:lower:]' '[:upper:]'` | Convert text to UPPERCASE |
| `!tac` | Reverse line order (bottom to top) |
| `!rev` | Reverse characters on each line |

---

## Insert Command Output (`:r !`)

**Usage:** Inserts the output of a command *below* your cursor without overwriting text.

| Command | Action |
| --- | --- |
| `:r !date` | Insert current timestamp |
| `:r !ls` | Insert list of files in current directory |
| `:r !curl -s [URL]` | Fetch and insert content from a URL |

---

## Selecting a Function (no plugin)

Vim's built-in tricks to grab a whole function without treesitter text objects.
Keywords: function, select function, whole function, brace, %, matchit, text object.

| Sequence | Selects |
| --- | --- |
| `V%` | From current line to matching `{` / `}` / `(` / `)` / `[` / `]` (works well in C-family, JS; Lua `function`/`end` needs the built-in `matchit` plugin) |
| `Vj...j` | Visual-line then extend downward manually — language-agnostic fallback |
| `V]]` / `V][` | Extend to next section start / end (varies by filetype) |

Combine with `<leader>ay` after selecting.

For semantic `af`/`if`/`ac`/`ic` text objects you'd need `nvim-treesitter-textobjects`, but on nvim 0.12 that requires `brew install tree-sitter` (v2 branch). Deferred.

---

## Capture Command Output (`:redir`)

**Usage:** Capture the *messages* / output of one or more `:` commands into a register or file.
Keywords: redir, redirect, capture, copy command output, messages, save output.

| Command | Action |
| --- | --- |
| `:redir @+` \| run command \| `:redir END` | Capture output to system clipboard (paste with `Cmd+V`) |
| `:redir @a` \| run command \| `:redir END` | Capture output to register `a` (paste with `"ap`) |
| `:redir > /tmp/out.txt` \| run command \| `:redir END` | Capture to a file |
| `:redir >> file` | Append instead of overwrite |

**Note:** commands like `:Inspect` don't accept `|`-chaining (no `-bar` attribute), so run the three lines separately:
```
:redir @+
:Inspect
:redir END
```
For `:Inspect` specifically, `:InspectTree` opens the whole tree as a real buffer — use `<C-w>w` to jump in, then `<leader>aY` to yank it.

---

## Code Review (diffview.nvim)

**Workflow:** in your shell, `git fetch origin && git checkout <pr-branch>`, then open nvim.
Keywords: code review, pull request, PR, diff, review, diffview.

**Pane convention:** in the two-pane view, **left = base** (default branch), **right = head** (your PR branch). The status line's `[-]` on diffview buffers is expected — those are virtual buffers, not files on disk.

| Key / Command | Action |
| --- | --- |
| `<leader>dm` | Open diffview: current branch vs default branch (the "PR diff") |
| `<leader>dv` | Open diffview: working tree (uncommitted changes) |
| `<leader>dh` | File history of current file |
| `<leader>dH` | Branch history browser |
| `<leader>dc` | Close diffview tab |
| `<leader>df` | Toggle file panel (hide while reading diff, show to navigate) |
| `]c` / `[c` | Next / previous change (hunk) within a file |
| `]f` / `[f` | Next / previous changed file (inside diffview) |
| `:DiffviewOpen main...HEAD` | Manual open against a specific base branch |
| `<tab>` / `<s-tab>` | Alt: next / previous file |
| `gf` | Open the real file in a new tab (edit / take notes) |
| `:DiffviewToggleFiles` | Hide / show the file panel |

One-time repo fix if `<leader>dm` can't find the default branch:
```sh
git remote set-head origin --auto
```

---

## Window Management (resize, zoom, fullscreen)

Keywords: resize, zoom, fullscreen, maximize, split, window, pane.

**Move focus between windows:** `<C-w>h/j/k/l`.

| Key / Command | Action |
| --- | --- |
| `<C-w>>` / `<C-w><` | Widen / narrow current window by 1 column |
| `<C-w>+` / `<C-w>-` | Taller / shorter by 1 row |
| `<C-w>=` | Equalize all windows |
| `<C-w>\|` | Maximize current window width |
| `<C-w>_` | Maximize current window height |
| `10<C-w>>` | Widen by 10 columns (prefix with count for bigger steps) |
| `:vertical resize 60` | Set exact width |
| `:vertical resize +10` | Widen by 10 in one shot |
| `:tab split` (`:tab sp`) | Zoom / fullscreen current window in a new tab |
| `:tabclose` (`:tabc`) | Unzoom — close the zoom tab, restore original layout |
| `gt` / `gT` | Next / previous tab |
| `g<Tab>` | Flip to previously-visited tab (great with `<leader>?`) |
| `<leader>?` | Open (or jump to) this cheatsheet in a tab |
| `:tabonly` (`:tabo`) | Close all tabs except current |
| `:only` (`:on`) / `<C-w>o` | Close all windows in current tab except current |
| `:tabonly \| only` | Collapse to a single clean window |
| `:qa` / `:qa!` / `:wqa` | Quit all / force / write-all-then-quit |

---

## Following Links (files, docs, back and forth)

Keywords: link, gf, go to file, jump back, jumplist, markdown link, open path, return.

| Key / Command | Action |
| --- | --- |
| `gf` | Open the file path under the cursor in this window |
| `<C-w>f` | …in a split |
| `<C-w>gf` | …in a new tab (keeps your place; `:tabc` or `g<Tab>` to return) |
| `gF` / `<C-w>gF` | Same, and jump to the line in `path:42` |
| `{Visual}gf` | Open exactly the selected text as a path |
| `<C-o>` / `<C-i>` | Back / forward through the jumplist (works across files) |
| `<C-^>` | Toggle to the previous (alternate) file |
| `:jumps` | List the jumplist |
| `<C-]>` / `<C-t>` | Follow a `:help` link (or LSP definition) / go back |
| `gx` | Open the URL or path under the cursor with the system handler |

Relative paths resolve from the current file's directory first, then cwd
(`'path'` = `.,,`). In Markdown put the cursor on the `(path)` part, not the
link text. `#` counts as part of a filename, so `gf` on `setup.md#install`
fails: Visual-select just `setup.md` and press `gf`. The jumplist is per window
(copied on split): after `<C-w>gf`, `<C-o>` reopens the old file *inside the new
tab*. To get back to the original tab, close it or `g<Tab>`.

---

## Search (fzf-lua + quickfix)

Keywords: search, grep, find, rg, directory, folder, picker, quickfix, results.

| Key / Command | Action |
| --- | --- |
| `<leader>ff` | Find files (cwd) |
| `<leader>fg` | Live grep (cwd) |
| `<leader>fG` | Live grep in the current file's directory |
| `<leader>f/` | Grep current buffer |
| `<leader>f?` | Search this cheatsheet; `<CR>` opens it at the line |
| `<leader>fb` / `<leader>fh` | Buffers / help tags |
| `<leader>fr` | Resume last picker where you left off |
| `:FzfLua live_grep cwd=some/dir` | Live grep in any directory |

**Inside the picker:**

| Key | Action |
| --- | --- |
| `<C-n>` / `<C-p>` | Next / previous result |
| `<CR>` | Open result |
| `<C-v>` / `<C-s>` / `<C-t>` | Open in vsplit / split / tab |
| `<Tab>` / `<M-a>` | Mark result / mark all |
| `<M-q>` | Send marked results to quickfix |
| `<S-Down>` / `<S-Up>` | Scroll preview |
| `<F4>` | Toggle preview |

**Walk results in the quickfix list** (`<M-a>` then `<M-q>` from the picker):

| Key / Command | Action |
| --- | --- |
| `j` / `k`, `<CR>` | Move in the list, open match in the window above |
| `]q` / `[q` | Next / previous match, from any window |
| `[Q` / `]Q` | First / last match |
| `<C-w>j` / `<C-w>k` | Focus list / back to file |
| `:cclose` / `:copen` | Hide / show the list (results are kept) |
| `:colder` / `:cnewer` | Previous / next quickfix list (earlier searches) |

---

## AI CLI Bridge (clipboard)

### Explain without leaving the diff

Select an unfamiliar expression in Visual mode and press `<leader>ae` (Space,
then a, then e). In Normal mode it explains the current line; a count includes
more lines. The explanation appears beside your diff without moving focus.
Narrow terminals put the support panes below the diff.

| Key / Command | Action |
| --- | --- |
| `<leader>ae` | Explain the current line or exact visual selection |
| `<leader>aa` | Ask a specific question about the current line or exact visual selection |
| `<leader>af` | Focus the explanation to read/scroll/select it |
| `<leader>aq` | Continue the current thread about the captured selection |
| `<leader>ap` | Pin selected text or the current line into private context notes |
| `<leader>an` | Edit the pinned context pane; `:w` saves |
| `<leader>ar` / Enter in a support pane | Return to the captured code position |
| `<leader>ax` / `q` in a support pane | Close support panes and cancel a pending explanation |
| `<leader>aE` / `<leader>aA` / `<leader>aQ` | Explain / ask / follow up with read-only tools and repo instructions |
| `:ReviewTools` | Toggle read tools as the default for `ae` / `aa` |
| `:ReviewContext` | Reopen the last explanation and notes |

The backend defaults to Copilot CLI using its configured model. Authenticate
with `copilot login` if necessary. To use Claude Code instead, set
`vim.g.review_context_provider = 'claude'` in `lua/local.lua`, an optional
per-machine file that `init.lua` loads before anything reads the setting and
that Git ignores (authenticate with `claude auth login`). The bridge invokes
the executable directly, not your shell aliases. It disables assistant tools;
the explanation uses the supplied selection, up to 25 surrounding lines on
either side, and your pinned notes.
Requests go to the selected assistant provider only when you ask.

Uppercase keys (`aE`, `aA`, `aQ`) run the same request with read-only file
tools (Copilot: `view,glob,grep`; Claude: `Read,Grep,Glob`) and load repo
custom instructions (`AGENTS.md`, `CLAUDE.md`, ...). No shell, edits, or MCP.
Follow-ups (`aq`) keep the thread's mode. Set `vim.g.review_context_tools = true`
in `init.lua` (or run `:ReviewTools`) to make lowercase keys use tools too.
Tool reads see the working tree, not the Diffview revision you selected.

Bridge prompts stay out of your assistant session lists: Claude Code runs with
`--no-session-persistence`, and Copilot CLI (which always saves a session) runs
with its own `COPILOT_HOME` per workspace (repository root), kept in
`copilot-homes/<name>-<hash>/` inside this Neovim config directory. Git ignores
everything in that folder except its `.gitkeep`.
It is created on the first request by copying your Copilot `settings.json`
(model and other user settings) and `copilot-instructions.md` (used only by
the read-tool keys), and nothing else: no sessions, history, MCP servers or
managed state. Bridge sessions then accumulate there, not in your
own list. To change what is copied, list file names relative to `~/.copilot`
in `vim.g.review_context_copilot_seed` (`{}` copies nothing).

| Command | Action |
| --- | --- |
| `:ReviewCopilotHome` | Show this workspace's Copilot bridge home |
| `:ReviewCopilotHome recreate` | Delete it and copy your current settings again |
| `:ReviewCopilotHome remove` | Delete it; the next request creates a fresh one |
| `:ReviewCopilotHome! remove` | Delete the bridge homes of every workspace |

To ask something specific, select code and press `<leader>aa`, then type your
question and Enter. For example: “What does this expand to if the path contains
spaces?” No prior explanation is needed. The code is captured before the input
prompt opens; the question and answer appear in the existing support pane and
are saved together. Escape or an empty question sends nothing. The shortcut
also appears in the Diffview code pane's `g?` help.

Diffview selections use the actual pane contents and its commit/index label.
An old-side selection never silently becomes the working-tree version.
Values in explanations are inferred or example values, not executed traces.
Pinned facts are snapshots with a source location; they do not update as code
changes. Follow-ups (`aq`) stay attached to the last explained or questioned
selection. Each follow-up appends your question and the AI reply to the pane,
and sends the earlier questions and replies in order as context. Scroll up in
the explanation pane to reread the thread. Use `ae` or `aa` to start a new
thread when you reach a different blocker.

Notes and the current conversation live under
`stdpath('state')/review-context/<repository-id>/`, outside the checkout. Pins
save immediately; edited notes save with `:w`, on leaving the buffer, or on
exit. `:ReviewContext` restores the conversation after restarting; the original
Diffview must be reopened manually to restore a revision that is no longer
displayed. This support pane works with ordinary file buffers and Diffview;
the separate CodeReview plugin's custom buffers are not yet adapted.

These private notes do not post PR comments. In an existing `:CodeReview`
session, `<leader>cc` still opens its comment editor and `<leader>cs` submits.

### Organize files in the Diffview panel

Long file-panel rows wrap so filenames and paths remain readable. Added and
untracked files use a single code pane; modified files retain their normal
comparison layout. File navigation and native marks preserve reading positions
within the open review.

Use `:Notifications` or `<leader>nh` to open mini.notify's complete session
history in a separate tab. The buffer supports normal selection and yanking;
`q` closes it. These notifications have their own history, separate from
`:messages`.

Branch/PR and uncommitted comparisons use Diffview's existing file panel for
review ordering. Each file has a virtual review label beside its normal Git status:
`[todo]` = not yet reviewed, `[done]` = done, `[later]` = come back later.

| Key | Action |
| --- | --- |
| `<leader>ao` / `:ReviewRoute` | Focus the existing file panel |
| `g?` in the file panel | Native help, including these review shortcuts |
| `gs` in the file panel | Cycle default → AI → custom order |
| `gd` / `ga` / `gc` in the file panel | Select default / saved AI / saved custom order |
| `i` in default or AI order | Toggle tree/list view; each choice is saved |
| `J` / `K` in the file panel | Move the selected file down/up and save as custom |
| `md` in the file panel | Mark done |
| `ml` in the file panel | Mark come back later |
| `mn` in the file panel | Reset to not yet reviewed |
| Enter / `<Tab>` / `<S-Tab>` | Normal Diffview open/next/previous, following your order |
| `]r` / `[r` | Next/previous file in the same panel order |
| `go` in the file panel | Generate or replace the saved AI order |

There is no separate route window. Opening the panel does not call an assistant.
Manual ordering uses a flat list so files can move across directories; the normal
Git statuses, diff statistics, file paths, and selection behavior stay in the
native panel. Review labels do not stage files or submit GitHub reviews.

The panel's `Order:` line shows the active choice. Default supports Diffview's
native tree/list view (`i`), including folder folding and review labels. Its
tree/list choice is restored when switching back or reopening the comparison.
AI order defaults to a directory tree within each review group. Group order is
preserved; directories appear where their first suggested file occurs, bringing
their other files together. The same directory can appear in multiple groups.
Navigation follows the displayed tree, and normal folder folding works. Press
`i` for the original flat AI sequence; this choice is saved separately from the
default layout. Custom order uses a flat list. Orders are saved independently;
switching never overwrites either. `J`/`K` edits the displayed order and saves the result as custom, leaving
the saved AI order intact. Before any manual edits, custom uses the default order.

All orders, the active choice, and review marks save automatically and privately.
Committed reviews are scoped to the repository, exact compared commits, and
visible file set. They survive refreshes and Neovim restarts. Review marks are
shared across the three orders. Previously saved single orders become custom;
old read markers become `done`.

`ga` (or cycling into AI with `gs`) reuses the saved suggestion without a new
request. If none exists, it generates one. `go` explicitly requests a fresh
suggestion using the same assistant as explanations and bounded diff excerpts,
then selects the AI order. Review marks, custom order, and every changed file
are retained. AI suggestions partition the diff into named review tasks, each
with a shared review question and a contiguous list of files. Group headings
and questions appear as virtual lines above each group's tree or list in AI
mode and remain visible when folders are collapsed; native file navigation
skips them. Custom and default orders do not display AI groups. Use `go` to replace
an older saved suggestion with the new grouped format.

Large patches are sampled across the diff, including the beginning and end,
instead of sending only their first lines. The assistant still sees incomplete
code. Responses with missing/duplicate IDs or groups mixing Git sections are
rejected, retaining the previous orders. A manual move or switching to a saved
order cancels a pending suggestion. Suggested dependencies are inferred,
not proven. Set `vim.g.review_route_priority = 'risk'` before requesting a
suggestion to prioritize consequential changes instead of understanding.

Use `<leader>dv` / `:DiffviewOpen` for uncommitted changes, or
`:DiffviewOpen --cached` for staged changes only. The same review shortcuts work.
Working-tree state is saved per worktree, comparison, and path filter. Adding
or removing changed files preserves the remaining files' orders and marks.

Staged and unstaged entries have separate marks, including when they share a
path. `J`/`K` and AI ordering operate within each section. Native staging and
unstaging still work; an entry newly appearing in another section starts at
`todo`. On opening or refreshing (`R`), saved diffs are checked asynchronously;
an entry whose diff changed returns to `todo`, while unchanged entries keep
their marks. The tree/list choice and all orders survive restarting Neovim.

AI excerpts use each entry's actual comparison (HEAD/index/working tree),
including untracked files, renames, and deletions. A response is discarded if
those diffs change during the request. These checks use saved files and the Git
index; save buffer edits and refresh to update their review state. File-history
views retain their ordinary behavior.

### Existing clipboard workflow

Send code from nvim to an AI CLI (Copilot CLI, Claude Code, ...) running in another terminal tab.
Keywords: ai, copilot, claude, chat, ask, reference, selection, share.

**Workflow:**
1. `Cmd+T` in Terminal.app for a new tab; run `copilot` or `claude` there.
2. In nvim, select code (or none for whole buffer) and yank with the keymaps below.
3. `Cmd+\`` back to the AI tab, `Cmd+V`, hit enter.

| Key | Action |
| --- | --- |
| `<leader>ay` (visual mode) | Yank selection + `@path:lines` header to system clipboard |
| `<leader>ay` (normal mode) | Yank current line + `@path:line` header (prefix count: `5<leader>ay` = 5 lines) |
| `<leader>aY` (normal mode) | Yank whole buffer + `@path:lines` header |

The formatted paste looks like:
```
@src/foo.lua:10-25
```lua
... code ...
```
```
The `@path` reference lets both `copilot` and `claude` read the file themselves for extra context.
Each line in the body is prefixed with its buffer line number, so the assistant can refer to lines unambiguously.
Inside diffview the header resolves to the real file path, with a `(staged)` or `(at <sha>)` suffix when the pane is not the working file.

---

## Coauthor threads

Keywords: comment, review, document, thread, agent, copilot, claude, coauthor.

Comment on a document without editing it, hand the comments to an agent, and
converse per thread. Comments live outside the repository; the `coauthor` CLI
(installed by `make deps`) stores them. Markdown files, and any file that
already has threads, are on automatically. Design: `docs/coauthor.md`.

| Key / Command | Action |
| --- | --- |
| `<leader>tc` | Comment on the line, the selected characters (`v`) or the selected lines (`V`); inside a thread, reply to it |
| `]n` / `[n` | Next / previous thread (only in buffers where coauthor is on) |
| `<leader>tt` | Side split with the cursor's thread; it follows the cursor |
| `<leader>tl` | Threads to quickfix: orphans first, then by line |
| `<leader>tx` | Resolve the thread under the cursor |
| `<leader>tr` (visual) | Re-anchor a thread to the selected characters or lines: pick it (orphans first, then drifted, then the rest) |
| `<leader>ts` | Submit: save, lock the buffer, yank the agent prompt |
| `<leader>td` | Diff against the copy taken at submit (again to close) |
| `:CoauthorDone` | End the round when the agent forgot `coauthor done` |
| `:CoauthorCancel` | End the round without waiting |
| `:Coauthor` | Turn threads on or off for this buffer |

**A round:** `<leader>ts` saves the document, locks it (read-only, not
modifiable) and yanks a prompt like ``Address the open comment threads on
@docs/plan.md: run `coauthor list docs/plan.md` and follow its instructions.``
Paste it into Copilot CLI or Claude Code. Agent replies appear as they land and
you can keep commenting; the document reloads only when the agent runs
`coauthor done` (or you run `:CoauthorDone`). Then one notification sums up the
round, e.g. `3 replies · 1 edit · 1 orphaned`, and `<leader>td` shows what changed.
The reload is a single `u`.

Moved or renamed a document? `coauthor mv OLD NEW` brings its threads along;
`coauthor prune` deletes threads of documents that no longer exist, and
`coauthor path DOC` prints where a document's threads are stored.

In the side split: `<CR>` jumps to the thread in the document, `x` resolves it,
`a` accepts a drifted anchor (save first), `r` re-anchors it, `q` closes. `r`
selects a suggested range in the document (where the agent's last reply says
it edited, else the thread's lines); adjust the selection if needed, then `<CR>`
anchors the thread there, or `<Esc>` cancels. A re-anchor saves the document
and keeps the old text as `was:` until the thread is resolved. Its pinned **Needs anchor**
section lists threads whose text is gone, as `was line N` with the old text.
The statusline shows `awaiting me N · awaiting ai N · orphan N` in coauthor
buffers.

### Experimental

| Key | Action |
| --- | --- |
| `<leader>tf` | The thread under the cursor in a float; moving the cursor closes it |
| `<leader>tS` | Submit and run the agent headless; its exit ends the round (`:CoauthorCancel` stops it) |

Headless submit uses the bridge's provider (`vim.g.review_context_provider`,
Copilot by default) and allows it only to edit the document and run `coauthor`:
Claude Code gets `--permission-mode dontAsk --allowedTools "Bash(coauthor *)"
"Edit(./<doc>)"`, Copilot CLI `--allow-tool=shell(coauthor:*),write(<doc>),read`.
It runs from the document's Git root. With Claude Code's sandbox enabled, add
`sandbox.filesystem.allowWrite: ["~/.local/state/coauthor"]` to its settings, or
the agent cannot record replies.

A commented line's number, and commented characters themselves, are coloured by
whose turn it is: peach awaiting you, blue awaiting the agent. On a line with
several threads, the one on the characters under the cursor is used, then one on
the whole line, then the nearest; `V` then `<leader>tc` always starts a new one. A dim `t1` at the end of the first line names the
thread. `:w` saves where anchors moved to.

---

## Folds (show / hide collapsed lines)

Keywords: fold, unfold, collapse, expand, diff folds, show full file.

| Key | Action |
| --- | --- |
| `zR` | Open **all** folds (show full file, incl. unchanged diff context) |
| `zM` | Close all folds |
| `zo` / `zc` | Open / close fold under cursor |
| `za` | Toggle fold under cursor |
| `zj` / `zk` | Jump to next / previous fold |

---
