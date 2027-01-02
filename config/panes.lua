local M = {}
local pane = vim.env.TMUX_PANE
local tmux = vim.env.TMUX and pane and pane:match("^%%%d+$") and vim.fn.executable("tmux") == 1

-- Tmux can report the launcher or shell as pane_current_command on macOS.
-- Register the UI process itself. Headless children must never claim its pane.
local registered = false
local function advertise(enabled)
  if registered == enabled or (enabled and #vim.api.nvim_list_uis() == 0) then return end
  local args = { "tmux", "set-option", "-pt", pane, "@nixvim_navigation",
    enabled and tostring(vim.fn.getpid()) or "0" }
  if enabled then vim.list_extend(args, { ";", "list-keys", "-T", "root", "M-H" }) end
  local result = vim.system(args, { text = true }):wait(1000)
  registered = enabled
  if enabled and (result.code ~= 0 or not (result.stdout or ""):find("@nixvim_registered", 1, true)) then
    vim.notify("Nixvim pane navigation inactive. Reload the paired tmux config with Ctrl-Space r.",
      vim.log.levels.WARN)
  end
end

-- Move the shared border in screen coordinates. At the right or bottom
-- edge, the neighbouring window owns the divider we want to drag.
local function drag_divider(key)
  if vim.api.nvim_win_get_config(0).relative ~= "" then return end
  local horizontal = key == "h" or key == "l"
  local current = vim.fn.winnr()
  local owner = current
  if vim.fn.winnr(horizontal and "l" or "j") == current then
    owner = vim.fn.winnr(horizontal and "h" or "k")
    if owner == current then return end
  end
  local drag = horizontal and vim.fn.win_move_separator or vim.fn.win_move_statusline
  return drag(owner, (key == "h" or key == "k") and -5 or 5) == 1
end

-- Match tmux's 500 ms repeat window without blocking input or permanently
-- shadowing normal commands (notably J to join lines and K for LSP help).
local repeat_ns = vim.api.nvim_create_namespace("nixvim_resize")
local stop_repeat
local function resize(key)
  if stop_repeat then stop_repeat() end
  if not drag_divider(key) then return end
  local buf = vim.api.nvim_get_current_buf()
  local saved = {}
  local timer, leave
  local function stop()
    if stop_repeat ~= stop then return end
    stop_repeat = nil
    vim.fn.timer_stop(timer)
    vim.on_key(nil, repeat_ns)
    vim.api.nvim_del_autocmd(leave)
    for lhs, old in pairs(saved) do
      vim.keymap.del("n", lhs, { buffer = buf })
      if old.buffer == 1 then vim.fn.mapset("n", false, old) end
    end
  end
  local function extend()
    if timer then vim.fn.timer_stop(timer) end
    timer = vim.fn.timer_start(500, stop)
  end
  stop_repeat = stop
  for _, lhs in ipairs({ "H", "J", "K", "L" }) do
    saved[lhs] = vim.fn.maparg(lhs, "n", false, true)
    vim.keymap.set("n", lhs, function()
      drag_divider(lhs:lower())
      extend()
    end, { buffer = buf, nowait = true })
  end
  vim.on_key(function(_, typed)
    if typed ~= "" and not saved[typed] then stop() end
  end, repeat_ns)
  leave = vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave", "ModeChanged" }, { callback = stop })
  extend()
end

local opposite = { h = "l", j = "k", k = "j", l = "h" }
local function move(key, direction)
  if vim.api.nvim_win_get_config(0).relative ~= "" or vim.fn.pumvisible() == 1 then return end
  local current, target = vim.fn.winnr(), vim.fn.winnr(key)
  if target == current and tmux then
    -- Keep tmux zoom while there are editor splits to navigate. With one
    -- editor window, native select-pane can unzoom and reach the hidden panes.
    local wrap = "#{==:#{window_panes},1}"
    if vim.fn.winnr("$") > 1 then
      wrap = "#{||:#{window_zoomed_flag}," .. wrap .. "}"
    end
    local result = vim.system({ "tmux", "if-shell", "-Ft", pane, wrap, "display-message -p wrap",
      "select-pane -t " .. pane .. " -" .. direction }, { text = true }):wait(250)
    if result.stdout ~= "wrap\n" then return end
  end
  if target == current then
    target = vim.fn.winnr(vim.fn.winnr("$") .. opposite[key])
  end
  if target ~= current then vim.api.nvim_set_current_win(vim.fn.win_getid(target)) end
end

function M.setup()
  local function map(key, command, desc)
    vim.keymap.set("n", "<leader>" .. key, "<Cmd>" .. command .. "<CR>", { desc = desc })
  end
  map("<Bar>", "vsplit", "Split right")
  map("-", "split", "Split below")
  map("<Bslash>", "botright vsplit", "Full-height split right")
  map("_", "botright split", "Full-width split below")
  map("z", "ZoomWinTabToggle", "Zoom editor window")
  vim.keymap.set("n", "<A-p>", "<Cmd>ZoomWinTabToggle<CR>", { desc = "Zoom editor window" })
  for key, item in pairs({
    h = { "L", "left" }, l = { "R", "right" },
    j = { "D", "down" }, k = { "U", "up" },
  }) do
    vim.keymap.set({ "n", "i", "x", "t" }, "<M-" .. key:upper() .. ">", function()
      move(key, item[1])
    end, { desc = "Focus " .. item[2] .. " window or pane" })
    vim.keymap.set("n", "<leader>" .. key:upper(), function() resize(key) end,
      { desc = "Move divider " .. item[2] })
  end
  if tmux then
    vim.api.nvim_create_autocmd({ "UIEnter", "VimEnter", "VimResume" }, { callback = function() advertise(true) end })
    vim.api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, { callback = function() advertise(false) end })
  end
end
return M
