-- One registry drives the keymaps, universal picker and context menu.
local M = {}
local project = require("projects")
local api, fn = vim.api, vim.fn
local items = {}
local function add(keys, title, action, when)
  if type(action) == "string" then
    local cmd = action
    action = function() vim.cmd(cmd) end
  end
  items[#items + 1] = { title = title, run = action, keys = keys, when = when }
  if keys then vim.keymap.set("n", keys, action, { desc = title }) end
end

local function palette(context)
  local rows = {}
  for _, item in ipairs(items) do
    local relevant = item.when and item.when()
    if not context or relevant then
      local key = (item.keys or ""):gsub("<leader>", "Space "):gsub("<space>", "Space")
      table.insert(rows, { display = item.title .. "   " .. key, run = item.run, relevant = relevant })
    end
  end
  table.sort(rows, function(a, b)
    if (a.relevant == true) ~= (b.relevant == true) then return a.relevant == true end
    return a.display < b.display
  end)
  if not context then
    for name, command in pairs(vim.tbl_extend("force", api.nvim_get_commands({ builtin = false }),
        api.nvim_buf_get_commands(0, {}))) do
      if type(name) == "string" then
        table.insert(rows, { display = ":" .. name, run = function()
          if command.nargs == "0" then vim.cmd(name) else api.nvim_feedkeys(":" .. name .. " ", "n", false) end
        end })
      end
    end
  end
  local actions = require("telescope.actions")
  require("telescope.pickers").new({}, {
    prompt_title = context and "Actions here" or "Command palette",
    finder = require("telescope.finders").new_table({ results = rows,
      entry_maker = function(row) return { ordinal = row.display, display = row.display, value = row.run } end }),
    sorter = require("telescope.config").values.generic_sorter({}),
    attach_mappings = function(buf)
      actions.select_default:replace(function()
        local row = require("telescope.actions.state").get_selected_entry()
        actions.close(buf)
        if row then vim.schedule(row.value) end
      end)
      return true
    end,
  }):find()
end

local function search(mode, scope)
  return function()
    local cwd = project.root or fn.getcwd()
    if scope == "package" then
      cwd = project.package()
      if not cwd then return vim.notify("No active package") end
    elseif scope == "directory" then cwd = fn.expand("%:p:h") end
    if cwd == "/" or cwd == fn.expand("~") then return vim.notify("Select a narrower directory") end
    require("telescope.builtin")[mode]({ cwd = cwd, file_ignore_patterns = {
      "/%.git/", "node_modules/", "%.build/", "%.venv/", "__pycache__/", "target/debug/", "target/release/",
    } })
  end
end

local function call(module, method, ...)
  local args = { ... }
  return function() require(module)[method](unpack(args)) end
end

function M.setup()
  local function always() return true end
  local function active() return project.root ~= nil end
  local function git() return vim.b.gitsigns_status_dict ~= nil end
  local function lsp() return #vim.lsp.get_clients({ bufnr = 0 }) > 0 end
  local function issues() return #vim.diagnostic.get(0, { lnum = fn.line(".") - 1 }) > 0 end
  local function tests() return not project.external() and (vim.bo.filetype == "python" or vim.bo.filetype == "go") end
  local function package()
    return active() and not project.external() and (tests() or vim.tbl_contains(
      { "nix", "swift", "cpp", "c", "rust" }, vim.bo.filetype))
  end

  vim.keymap.set("n", "<leader>P", function() palette(false) end, { desc = "Command palette" })
  vim.keymap.set("n", "<leader><CR>", function() palette(true) end, { desc = "Actions here" })
  add("<leader>fp", "Switch project", project.pick, always)
  add("<leader>.", "Scratchpad", project.scratch, always)
  add("<leader>ph", "Project health", "ProjectHealth", always)
  add(nil, "Project settings", "ProjectSettings", active)
  add(nil, "Use current directory as project", "ProjectHere", function() return not active() end)
  add("<leader><space>", "Find files", search("find_files"), always)
  add("<leader>ff", "Find project files", search("find_files"))
  add("<leader>/", "Search project", search("live_grep"), always)
  add("<leader>f/", "Search package", search("live_grep", "package"), active)
  add("<leader>f.", "Find in file directory", search("find_files", "directory"))
  add("<leader>fw", "Search word in project", search("grep_string"), always)
  add("<leader>co", "Document symbols", "Telescope lsp_document_symbols", lsp)
  add("<leader>cp", "Preview definition", call("workbench", "definition"), lsp)
  add(nil, "Rename symbol", vim.lsp.buf.rename, lsp)
  add(nil, "Code actions", vim.lsp.buf.code_action, lsp)
  add(nil, "Format file", function() require("conform").format({ timeout_ms = 3000 }) end, always)
  add(nil, "Intelligence", "Intelligence", always)
  add(nil, "All editor commands", "Telescope commands")
  add(nil, "Search keybindings", "Telescope keymaps")
  add(nil, "Toggle Markdown rendering", "RenderMarkdown toggle", function() return vim.bo.filetype == "markdown" end)
  add(nil, "Switch C or C++ header and implementation", "Ouroboros", function()
    return vim.bo.filetype == "cpp" or vim.bo.filetype == "c"
  end)
  add(nil, "Suggest a diagnostic fix", call("inline_agent", "fix"), issues)
  add("<leader>ee", "Reported diagnostics", "Trouble diagnostics toggle", issues)
  add("<leader>ef", "File diagnostics", "Trouble diagnostics toggle filter.buf=0", issues)
  add("<leader>eq", "Quickfix", "Trouble qflist toggle")
  add("<leader>el", "Location list", "Trouble loclist toggle")
  add("<leader>er", "References", "Trouble lsp_references toggle", lsp)
  add("<leader>es", "Symbol outline", "Trouble symbols toggle", lsp)
  add("<leader>ud", "Toggle diagnostic lines", "DiagnosticLines")
  add("<leader>uf", "Toggle format on save", "FormatOnSave")
  add("<leader>un", "Notification history", "NotificationHistory")
  add("<leader>uz", "Zen mode", call("zen-mode", "toggle"))
  add("<leader>ui", "Preview local image", call("workbench", "image"), function() return vim.bo.filetype == "oil" end)
  add("<leader>rn", "Test nearest", call("checks", "run", "nearest"), tests)
  add("<leader>rf", "Test file", call("checks", "run", "file"), tests)
  add("<leader>ra", "Test package", call("checks", "run", "package"), package)
  add("<leader>rP", "Check project", call("checks", "check"), package)
  add("<leader>rl", "Rerun last test", call("checks", "run", "last"), function() return project.get("test") ~= nil end)
  add("<leader>rs", "Neotest summary", call("checks", "summary"), tests)
  add("<leader>ro", "Neotest output", call("checks", "output"), tests)
  add("<leader>rw", "Toggle Neotest watch", call("checks", "watch"), tests)
  add("]h", "Next Git hunk", call("gitsigns", "nav_hunk", "next"))
  add("[h", "Previous Git hunk", call("gitsigns", "nav_hunk", "prev"))
  add("<leader>gp", "Preview hunk", call("gitsigns", "preview_hunk"), git)
  add("<leader>ga", "Stage hunk", call("gitsigns", "stage_hunk"), git)
  vim.keymap.set("x", "<leader>ga", ":Gitsigns stage_hunk<CR>", { desc = "Stage selected lines" })
  add("<leader>gr", "Discard hunk with confirmation", call("review", "reset"), git)
  add("<leader>gb", "Blame line", call("gitsigns", "blame_line"), git)
  add("<leader>gd", "Diff current file", call("gitsigns", "diffthis"), git)
  add("<leader>gl", "File history", "DiffviewFileHistory %", git)
  add("<leader>gB", "Open line on GitHub", call("review", "github"), git)
  add("<leader>gw", "Switch worktree", call("review", "worktrees"), git)
  add("<leader>gg", "LazyGit", call("review", "lazygit"), git)
  add("<leader>gv", "Review changes", "DiffviewOpen", git)
  add("<leader>gx", "Close review", "DiffviewClose")
end
return M
