local M = {}
local pane = vim.env.TMUX_PANE
local tmux = vim.env.TMUX and pane and pane:match("^%%%d+$") and vim.fn.executable("tmux") == 1

-- The matching tmux bindings only forward keys while this editor opts in.
-- Do not advertise headless editors, e.g. Neotest children.
local function advertise(enabled)
  if not tmux or #vim.api.nvim_list_uis() == 0 then return end
  vim.system({ "tmux", "set-option", "-pt", pane, "@nixvim_navigation", enabled and "1" or "0" }):wait(250)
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
    h = { "L", "vertical resize -5", "left" }, l = { "R", "vertical resize +5", "right" },
    j = { "D", "resize +5", "down" }, k = { "U", "resize -5", "up" },
  }) do
    vim.keymap.set({ "n", "i", "x", "t" }, "<M-" .. key:upper() .. ">", function()
      move(key, item[1])
    end, { desc = "Focus " .. item[3] .. " window or pane" })
    map(key:upper(), item[2], "Editor " .. item[2])
  end
  if tmux then
    vim.api.nvim_create_autocmd({ "VimEnter", "VimResume" }, { callback = function() advertise(true) end })
    vim.api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, { callback = function() advertise(false) end })
  end
end
return M
