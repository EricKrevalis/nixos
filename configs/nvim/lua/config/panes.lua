-- claude and shells as tmux panes next to nvim, opened and hidden from here, found by their titles:
-- editor, agent, shell:<folder>. outside tmux the claude and shell keys point to <leader>p.
local M = {}

local in_tmux = vim.env.TMUX ~= nil and vim.env.TMUX_PANE ~= nil
local me = vim.env.TMUX_PANE -- nvim's own pane
local warn = vim.log.levels.WARN

-- tmux, output without the trailing newline. outside tmux it finds the server where home/tmux.nix runs it.
local tmux_env = { TMUX_TMPDIR = vim.env.TMUX_TMPDIR or vim.env.XDG_RUNTIME_DIR }
local function tmux(...)
  return vim.trim(vim.system({ "tmux", ... }, { text = true, env = tmux_env }):wait().stdout or "")
end

-- panes of this session, also the hidden ones: id -> { title, window }.
local function panes()
  local out = {}
  if not in_tmux then return out end
  for line in tmux("list-panes", "-s", "-t", me, "-F", "#{pane_id}\t#{pane_title}\t#{window_id}"):gmatch("[^\n]+") do
    local id, title, win = line:match("^(%S+)\t(.*)\t(%S+)$")
    if id then out[id] = { title = title, window = win } end
  end
  return out
end

local function find(title)
  for id, p in pairs(panes()) do
    if p.title == title then return id end
  end
end

local function my_window() return tmux("display", "-p", "-t", me, "#{window_id}") end
local function visible(id) return tmux("display", "-p", "-t", id, "#{window_id}") == my_window() end

-- hidden panes wait in a window named hidden, still running.
local function hide(id)
  local hidden
  for line in tmux("list-windows", "-t", me, "-F", "#{window_id} #{window_name}"):gmatch("[^\n]+") do
    hidden = hidden or line:match("^(@%d+) hidden$")
  end
  if hidden then
    tmux("join-pane", "-d", "-s", id, "-t", hidden)
  else
    tmux("break-pane", "-d", "-s", id, "-n", "hidden")
  end
end

-- folder of the open file, in oil the folder shown, else nvim's working folder.
local function here()
  if vim.bo.filetype == "oil" then return require("oil").get_current_dir() end
  local file = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= "" or file == "" then return vim.fn.getcwd() end
  return vim.fn.fnamemodify(file, ":p:h")
end

local function not_in_project() vim.notify("not in a project: space p moves it there") end

-- the close popup (configs/tmux/close.sh) reaches this nvim through its pane.
if in_tmux then
  tmux("set-option", "-p", "-t", me, "@nvim", vim.v.servername)
  vim.api.nvim_create_autocmd("VimLeavePre", {
    callback = function() tmux("set-option", "-p", "-u", "-t", me, "@nvim") end,
  })
end

-- claude ---------------------------------------------------------------------

-- claude keeps its chats per folder in ~/.claude/projects, the path with every other character as "-".
local function has_chat(dir)
  local key = (dir:gsub("[^%w]", "-"))
  return #vim.fn.glob(vim.fn.expand("~/.claude/projects/") .. key .. "/*.jsonl", false, true) > 0
end

local agent_dir -- folder for the next new claude pane, set by the keys

-- right side, full height.
local function show_agent(id) tmux("join-pane", "-d", "-h", "-f", "-l", "38%", "-s", id, "-t", me) end

-- claude typed into the agent pane's shell through claude-pane, nvim's address in its environment.
local function start_claude(id, cmd_string, env)
  local words = {}
  for k, v in pairs(env or {}) do table.insert(words, k .. "=" .. vim.fn.shellescape(v)) end
  local args = cmd_string:gsub("^%S+", "", 1) -- drops "claude", keeps its arguments
  tmux("send-keys", "-t", id, "-l", "env " .. table.concat(words, " ") .. " claude-pane" .. args)
  tmux("send-keys", "-t", id, "Enter")
end

-- claudecode's terminal provider: a tmux pane titled agent instead of a terminal inside nvim.
-- always available, so claudecode never falls back to its own terminal.
M.agent = {
  setup = function() end,
  is_available = function() return true end,
  get_active_bufnr = function() return nil end,
}
function M.agent.open(cmd_string, env, _, focus)
  if not in_tmux then return not_in_project() end
  local id = find("agent")
  if id and not visible(id) then show_agent(id) end
  if not id then
    id = tmux("split-window", "-d", "-h", "-f", "-l", "38%", "-t", me, "-c", agent_dir or vim.fn.getcwd(), "-P", "-F", "#{pane_id}")
    tmux("select-pane", "-t", id, "-T", "agent")
  end
  -- the pane stays a shell after claude quits, claude starts in it again.
  if tmux("display", "-p", "-t", id, "#{pane_current_command}") ~= "claude" then start_claude(id, cmd_string, env) end
  if focus ~= false then tmux("select-pane", "-t", id) end
end
function M.agent.close()
  local id = find("agent")
  if id then tmux("kill-pane", "-t", id) end
end
function M.agent.ensure_visible()
  local id = find("agent")
  if id and not visible(id) then show_agent(id) end
end
function M.agent.simple_toggle(cmd_string, env, config)
  if not in_tmux then return not_in_project() end
  local id = find("agent")
  if id and visible(id) then return hide(id) end
  M.agent.open(cmd_string, env, config, true)
end
M.agent.focus_toggle = M.agent.simple_toggle
M.agent.toggle = M.agent.simple_toggle

-- what pane id shows, with the color codes for escapes
local function screen(id, escapes)
  if escapes then return tmux("capture-pane", "-p", "-e", "-t", id) end
  return tmux("capture-pane", "-p", "-t", id)
end

-- claude waits at an empty prompt: running, not working, vim insert mode, nothing typed (only the dim hint).
local function claude_idle(id)
  if tmux("display", "-p", "-t", id, "#{pane_current_command}") ~= "claude" then return false end
  local s = screen(id, true)
  if s:find("esc to interrupt", 1, true) or not s:find("-- INSERT --", 1, true) then return false end
  local input
  for line in s:gmatch("[^\n]+") do
    input = line:match("❯\194\160(.*)$") or input
  end
  if not input then return false end
  return (input:gsub("\27%[[%d;]*m", "")) == "" or input:find("^\27%[2m") ~= nil
end

-- the marked line of claude's command list or ide picker, indented unlike the prompt's own marker.
local function marked(id)
  local mark
  for line in screen(id):gmatch("[^\n]+") do
    mark = line:match("^%s+❯ (.*)$") or mark
  end
  return mark
end

-- check every 150ms until it returns something, then done(that). after ms: done(nil).
local function poll(ms, check, done)
  local start = vim.uv.now()
  local function tick()
    local r = check()
    if r ~= nil then return done(r) end
    if vim.uv.now() - start >= ms then return done(nil) end
    vim.defer_fn(tick, 150)
  end
  tick()
end

-- types /ide into claude and picks this nvim, each step once claude's screen shows the last one.
-- only at an empty prompt, never into typed text or while claude works.
local function reconnect(id, quiet)
  if not claude_idle(id) then
    if not quiet then vim.notify("claude is busy or has text typed, /ide there by hand", warn) end
    return
  end
  tmux("send-keys", "-t", id, "-l", "/ide")
  -- enter runs the marked command, so only once /ide is the marked one
  poll(2000, function()
    local m = marked(id)
    return m and m:find("^/ide%s") and true or nil
  end, function(typed)
    if not typed then return vim.notify("/ide is typed in claude, enter there by hand", warn) end
    tmux("send-keys", "-t", id, "Enter")
    -- the picker's marked line must be a neovim, else cancel
    poll(3000, function()
      local m = marked(id)
      if not m or m:find("^/") then return nil end
      return m:find("Neovim", 1, true) and "nvim" or "other"
    end, function(pick)
      if pick == "nvim" then
        tmux("send-keys", "-t", id, "Enter")
      elseif pick == "other" then
        tmux("send-keys", "-t", id, "Escape")
        vim.notify("/ide showed no neovim to pick, connect by hand", warn)
      else
        vim.notify("/ide showed no picker, connect by hand", warn)
      end
    end)
  end)
end
M.reconnect = function()
  local id = find("agent")
  if not id then return vim.notify("no claude pane") end
  M.agent.ensure_visible()
  reconnect(id)
end

-- start of process pid in seconds since boot, from /proc.
local function started(pid)
  local f = io.open("/proc/" .. pid .. "/stat")
  if not f then return end
  local ticks = f:read("*a"):match("%)%s+" .. ("%S+%s+"):rep(19) .. "(%d+)")
  f:close()
  return tonumber(ticks or "") and tonumber(ticks) / 100
end

-- the program in the foreground of pane id: the tpgid field of its shell.
local function foreground(id)
  local f = io.open("/proc/" .. tmux("display", "-p", "-t", id, "#{pane_pid}") .. "/stat")
  if not f then return end
  local pid = f:read("*a"):match("%)%s+" .. ("%S+%s+"):rep(5) .. "(%d+)")
  f:close()
  return pid
end

-- a claude older than this nvim doesn't reconnect on its own: /ide once this nvim's lock file
-- is there and claude sat at its empty prompt for two checks. a younger one finds this nvim by itself.
vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    if not in_tmux then return end
    local id = find("agent")
    if not id or tmux("display", "-p", "-t", id, "#{pane_current_command}") ~= "claude" then return end
    local pid, mine = foreground(id), started(vim.fn.getpid())
    local theirs = pid and started(pid)
    if not (theirs and mine and theirs < mine) then return end
    local idle = 0
    poll(120000, function()
      local cc = require("claudecode")
      if cc.is_claude_connected() then return "connected" end
      local port = cc.state.port
      if not port or not vim.uv.fs_stat(require("claudecode.lockfile").lock_dir .. "/" .. port .. ".lock") then return end
      idle = claude_idle(id) and idle + 1 or 0
      if idle >= 2 then return "idle" end
    end, function(r)
      if r == "idle" then
        reconnect(id, true)
      elseif r == nil then
        vim.notify("claude pane not connected: space a i once it's free", warn)
      end
    end)
  end,
})

-- show or hide claude. a new pane continues the folder's last chat, if there is one.
-- in_file: a new pane in this file's folder instead of the project folder.
function M.claude(in_file)
  return function()
    if in_file and find("agent") then return vim.notify("claude pane already open, space a q closes it") end
    agent_dir = in_file and here() or nil
    vim.cmd("ClaudeCode" .. (has_chat(agent_dir or vim.fn.getcwd()) and " --continue" or ""))
    agent_dir = nil
  end
end

-- stops the running claude, then a new pane with args. the old chat stays saved.
function M.claude_fresh(args)
  return function()
    vim.cmd("ClaudeCodeClose")
    vim.cmd("ClaudeCode" .. args)
  end
end

-- @file#L<line> into claude's prompt. claude drops the plain cursor position, only selections reach it.
function M.point_at_line()
  if vim.bo.buftype ~= "" then return vim.notify("not a file") end
  local line = vim.fn.line(".")
  vim.cmd(("ClaudeCodeAdd %% %d %d"):format(line, line))
end

-- one port per project folder: claude keeps the address it started with, a restarted nvim comes back on it.
-- a second nvim in the same folder gets claudecode's usual random port, that one reconnects by hand.
function M.port()
  local cwd, h = vim.fn.getcwd(), 0
  for i = 1, #cwd do h = (h * 31 + cwd:byte(i)) % 20000 end
  local port, tcp = 40000 + h, vim.uv.new_tcp()
  local free = tcp:bind("127.0.0.1", port)
  tcp:close()
  if free then return { min = port, max = port } end
end

-- shell ----------------------------------------------------------------------

-- shell pane under nvim, one per folder. shown: the key hides it. another folder's shell shown: swapped out.
local function shell(dir)
  if not in_tmux then return not_in_project() end
  local title, mine, want = "shell:" .. dir, my_window(), nil
  for id, p in pairs(panes()) do
    if p.title == title then
      want = id
    elseif vim.startswith(p.title, "shell:") and p.window == mine then
      hide(id)
    end
  end
  if want and visible(want) then return hide(want) end
  if want then
    tmux("join-pane", "-v", "-l", "30%", "-s", want, "-t", me)
  else
    want = tmux("split-window", "-v", "-l", "30%", "-t", me, "-c", dir, "-P", "-F", "#{pane_id}")
    tmux("select-pane", "-t", want, "-T", title)
  end
  tmux("select-pane", "-t", want)
end

vim.keymap.set("n", "<leader>s", function() shell(here()) end, { desc = "shell, this file's folder" })
vim.keymap.set("n", "<leader>S", function() shell(vim.fn.getcwd()) end, { desc = "shell, working folder" })
-- +new-window opens in the folder it runs in.
vim.keymap.set("n", "<leader>W", function()
  vim.system({ "ghostty", "+new-window" }, { cwd = here(), detach = true })
end, { desc = "ghostty window, this file's folder" })

-- moving into a project ------------------------------------------------------

-- session files from <leader>p, gone once the new nvim loaded one.
local moves = vim.fn.stdpath("state") .. "/project-move"
vim.api.nvim_create_autocmd("SessionLoadPost", {
  callback = function()
    if vim.startswith(vim.v.this_session, moves) then os.remove(vim.v.this_session) end
  end,
})

-- the nvim of an open project for dir that answers within 2s, its address.
local function project_nvim(dir)
  for line in tmux("list-panes", "-a", "-F", "#{session_path}\t#{@nvim}"):gmatch("[^\n]+") do
    local path, sock = line:match("^(.-)\t(.+)$")
    if path == dir and vim.uv.fs_stat(sock) then
      local r = vim.system({ "nvim", "--clean", "--headless", "--server", sock, "--remote-expr", "1" }):wait(2000)
      if r.code == 0 then return sock end
    end
  end
end

-- this nvim into its project's tmux session (the git repo, else the file's folder): a new window
-- shows the project, this one closes. open files, splits and cursor positions come along,
-- an open project's own nvim gets the files instead. asks before saving.
local function move_to_project()
  if in_tmux then return vim.notify("already in project " .. tmux("display", "-p", "#{session_name}")) end
  if not vim.env.WAYLAND_DISPLAY then return vim.notify("no desktop here: save, quit, then project <folder>") end
  local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
  local dir = vim.fs.root(0, ".git") or (file ~= "" and vim.fs.dirname(file)) or vim.fn.getcwd()
  dir = vim.uv.fs_realpath(dir) or dir

  local unsaved = {}
  for _, b in ipairs(vim.fn.getbufinfo({ bufmodified = 1 })) do
    if vim.bo[b.bufnr].buftype == "" then
      if b.name == "" then return vim.notify("a buffer without a file name has changes, save it first", warn) end
      table.insert(unsaved, "  " .. vim.fn.fnamemodify(b.name, ":~:."))
    end
  end
  if #unsaved > 0 then
    local msg = ("move to project %s?\n\nthe files are saved first.\na new window opens with the project.\nthis window closes.\n\nunsaved changes:\n%s\n")
      :format(vim.fs.basename(dir), table.concat(unsaved, "\n"))
    if vim.fn.confirm(msg, "&save and move\n&cancel", 2) ~= 1 then return end
    local ok, err = pcall(vim.cmd, "silent wall") -- silent: no hit-enter prompt after the dialog
    if not ok then return vim.notify(err, vim.log.levels.ERROR) end
  end

  local sock, session, open = project_nvim(dir), nil, {}
  if sock then
    -- the files into the project's nvim, the current one shown at the cursor
    for _, b in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
      if b.name ~= "" and vim.bo[b.bufnr].buftype == "" then table.insert(open, "badd " .. vim.fn.fnameescape(b.name)) end
    end
    if file ~= "" then
      local pos = vim.api.nvim_win_get_cursor(0)
      table.insert(open, "drop " .. vim.fn.fnameescape(file))
      table.insert(open, ("call cursor(%d, %d)"):format(pos[1], pos[2] + 1))
    end
  else
    -- panels like the tree don't come back from a session file, closed first
    for _, w in ipairs(vim.api.nvim_list_wins()) do
      if #vim.api.nvim_list_wins() > 1 and vim.bo[vim.api.nvim_win_get_buf(w)].buftype ~= "" then
        pcall(vim.api.nvim_win_close, w, true)
      end
    end
    session = ("%s-%d.vim"):format(moves, vim.fn.getpid())
    -- no curdir: absolute paths, the project folder becomes the working folder
    local keep = vim.o.sessionoptions
    vim.o.sessionoptions = "buffers,folds,tabpages,winsize"
    vim.cmd("mksession! " .. vim.fn.fnameescape(session))
    vim.o.sessionoptions = keep
  end

  -- every buffer out first, so the other nvim opens the files without a swap warning
  vim.cmd("silent! %bwipeout!")
  if sock then
    local sent = vim.system({ "nvim", "--clean", "--headless", "--server", sock, "--remote-expr", "execute(" .. vim.fn.string(open) .. ")" }):wait(2000)
    if sent.code ~= 0 then vim.notify("the project's nvim didn't take the files", warn) end
  end
  -- this window, focused before the new one opens. a shell nvim was started from would keep it open
  local ok, win = pcall(vim.json.decode, vim.system({ "niri", "msg", "--json", "focused-window" }, { text = true }):wait().stdout or "")
  local cmd = { "ghostty", "+new-window", "-e", vim.fn.exepath("project") }
  if session then vim.list_extend(cmd, { "--nvim-session", session }) end
  table.insert(cmd, dir)
  local r = vim.system(cmd, { text = true }):wait(5000)
  if r.code ~= 0 then
    if session then vim.cmd("source " .. vim.fn.fnameescape(session)) end
    return vim.notify("no ghostty window: " .. (r.stderr or ""), vim.log.levels.ERROR)
  end
  -- closed once nvim has quit, a window that already closed with nvim stays gone
  if ok and type(win) == "table" and win.id then
    local close = "while kill -0 %d 2>/dev/null; do sleep 0.05; done; niri msg action close-window --id %d"
    vim.system({ "sh", "-c", close:format(vim.fn.getpid(), win.id) }, { detach = true })
  end
  vim.cmd("qa!")
end

vim.keymap.set("n", "<leader>p", move_to_project, { desc = "move into the project in tmux" })

return M
