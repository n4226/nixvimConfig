local M = {}
local project = require("projects")
local fn = vim.fn
function M.lazygit()
  local buf = require("workbench").float("LazyGit", fn["repeat"]({ "" }, vim.o.lines - 6))
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "" })
  vim.bo[buf].modified = false
  fn.termopen({ "lazygit" }, { cwd = project.root or fn.getcwd(), on_exit = vim.schedule_wrap(function()
    if vim.api.nvim_buf_is_valid(buf) then vim.api.nvim_buf_delete(buf, { force = true }) end
    vim.cmd.checktime()
  end) })
  vim.keymap.set("t", "<Esc>", "<Esc>", { buffer = buf })
  vim.cmd.startinsert()
end

local function git(args, callback)
  local root = project.root or fn.getcwd()
  vim.system(vim.list_extend({ "git", "-C", root }, args), { text = true }, vim.schedule_wrap(function(result)
    if root ~= (project.root or fn.getcwd()) then return end
    if result.code ~= 0 then return vim.notify(result.stderr, vim.log.levels.WARN) end
    callback(vim.trim(result.stdout))
  end))
end

function M.worktrees()
  git({ "worktree", "list", "--porcelain", "-z" }, function(out)
    local roots = {}
    for field in out:gmatch("[^%z]+") do
      local path = field:match("^worktree (.+)")
      if path and fn.isdirectory(path) == 1 then table.insert(roots, path) end
    end
    vim.ui.select(roots, { prompt = "Switch worktree" }, function(path) if path then project.open(path) end end)
  end)
end

function M.github()
  local path, line = fn.expand("%:p"), fn.line(".")
  git({ "rev-parse", "--show-toplevel", "HEAD" }, function(info)
    local root, sha = info:match("^(.-)\n(%x+)$")
    if not root or not vim.startswith(path, root .. "/") then return vim.notify("File outside repository") end
    git({ "remote", "get-url", "origin" }, function(url)
      local slug = url:match("github%.com[:/]([%w_.-]+/[%w_.-]+)$")
      if not slug then return vim.notify("No GitHub origin") end
      local relative = path:sub(#root + 2):gsub("[^%w._~/-]", function(c) return ("%%%02X"):format(c:byte()) end)
      vim.ui.open("https://github.com/" .. slug:gsub("%.git$", "") .. "/blob/" .. sha .. "/" .. relative .. "#L" .. line)
    end)
  end)
end

function M.reset()
  if fn.confirm("Discard this hunk?", "&Discard\n&Cancel", 2) == 1 then require("gitsigns").reset_hunk() end
end
return M
