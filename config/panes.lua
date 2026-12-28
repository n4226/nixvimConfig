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
local function resize(key)
  if vim.api.nvim_win_get_config(0).relative ~= "" then return end
  local horizontal = key == "h" or key == "l"
  local current = vim.fn.winnr()
  local owner = current
  if vim.fn.winnr(horizontal and "l" or "j") == current then
    owner = vim.fn.winnr(horizontal and "h" or "k")
    if owner == current then return end
  end
  local drag = horizontal and vim.fn.win_move_separator or vim.fn.win_move_statusline
  drag(owner, (key == "h" or key == "k") and -5 or 5)
end

local function move(key, direction)
  if vim.api.nvim_win_get_config(0).relative ~= "" or vim.fn.pumvisible() == 1 then return end
  local target = vim.fn.winnr(key)
  if target ~= vim.fn.winnr() then
    vim.api.nvim_set_current_win(vim.fn.win_getid(target))
  elseif tmux then
    vim.system({ "tmux", "if-shell", "-Ft", pane, "#{==:#{window_zoomed_flag},0}",
      "select-pane -t " .. pane .. " -" .. direction })
  end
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
