local M = {}
local api, fn = vim.api, vim.fn
local project = require("projects")
local ns = api.nvim_create_namespace("current_line_diagnostics")
local history = {}

function M.diagnostics()
  local buf = api.nvim_get_current_buf()
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  if not project.get("lines", true) or vim.b.large_file or vim.bo.buftype ~= ""
      or vim.fn.mode():match("^[iR]") then return end
  local row = api.nvim_win_get_cursor(0)[1] - 1
  local lines = {}
  for _, item in ipairs(vim.diagnostic.get(buf, { lnum = row })) do
    local severity = vim.diagnostic.severity[item.severity]:lower()
    local group = "Diagnostic" .. severity:gsub("^.", string.upper)
    for line in item.message:gmatch("[^\r\n]+") do
      table.insert(lines, { { "  └ " .. line, group } })
      if #lines == 4 then break end
    end
    if #lines == 4 then break end
  end
  if #lines > 0 then api.nvim_buf_set_extmark(buf, ns, row, 0, { virt_lines = lines }) end
end

function M.notifications()
  require("telescope.pickers").new({}, {
    prompt_title = "Notifications",
    finder = require("telescope.finders").new_table({ results = history }),
    sorter = require("telescope.config").values.generic_sorter({}),
  }):find()
end

function M.definition()
  local buf, pos = api.nvim_get_current_buf(), api.nvim_win_get_cursor(0)
  local client = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/definition" })[1]
  if not client then return vim.notify("No definition provider here") end
  client.request("textDocument/definition", vim.lsp.util.make_position_params(0, client.offset_encoding),
    function(err, result)
      if buf ~= api.nvim_get_current_buf() or not vim.deep_equal(pos, api.nvim_win_get_cursor(0)) then return end
      local target = result and (result[1] or result)
      if err or not target or not (target.uri or target.targetUri) then return vim.notify("No definition found") end
      vim.lsp.util.preview_location(target, { border = "rounded", max_height = 20, focus_id = "definition" })
    end, buf)
end

function M.float(title, lines)
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local width = math.min(100, vim.o.columns - 6)
  api.nvim_open_win(buf, true, { relative = "editor", row = 1, col = math.floor((vim.o.columns - width) / 2),
    width = width, height = math.min(#lines + 1, vim.o.lines - 6), border = "rounded", title = " " .. title .. " " })
  vim.keymap.set("n", "q", "<Cmd>close<CR>", { buffer = buf, desc = "Close preview" })
  return buf
end

function M.image()
  local path = api.nvim_buf_get_name(0)
  if vim.bo.filetype == "oil" then
    local oil = require("oil")
    local entry = oil.get_cursor_entry()
    if not entry or not oil.get_current_dir() then return end
    path = oil.get_current_dir() .. entry.name
  elseif not vim.tbl_contains({ "png", "jpg", "jpeg", "webp", "gif", "bmp" }, fn.expand("%:e"):lower()) then
    path = fn.fnamemodify(fn.expand("%:p:h") .. "/" .. fn.expand("<cfile>"), ":p")
  end
  if fn.filereadable(path) ~= 1 then return vim.notify("Choose a local image in Oil or under the cursor") end
  local buf = M.float("Image · q closes", vim.fn["repeat"]({ "" }, 24))
  vim.bo[buf].modifiable = true
  local channel = api.nvim_open_term(buf, {})
  local size = ("%dx%d"):format(api.nvim_win_get_width(0), api.nvim_win_get_height(0) - 1)
  vim.system({ "chafa", "--format=symbols", "--colors=full", "--size=" .. size, "--", path },
    { timeout = 5000 }, vim.schedule_wrap(function(r)
      if api.nvim_buf_is_valid(buf) then
        local rendered = ((r.code == 0 and r.stdout or r.stderr) or ""):gsub("\n", "\r\n")
        api.nvim_chan_send(channel, rendered)
      end
    end))
end

function M.health()
  local pkg = project.package()
  local python = pkg and pkg .. "/.venv/bin/python"
  local lines = { "Project   " .. (project.root or "Standalone"), "Package   " .. (pkg or "—"),
    "Git       " .. (vim.b.gitsigns_head or "—"),
    "Python    " .. (python and fn.executable(python) == 1 and python or vim.env.VIRTUAL_ENV or "automatic"),
    "Format on save   " .. tostring(project.get("format", false)),
    "Directory " .. fn.getcwd(), "State     " .. fn.stdpath("state") .. "/projects",
    "Filetype  " .. vim.bo.filetype, "Large file mode   " .. tostring(vim.b.large_file == true),
    "LSP       " .. table.concat(vim.tbl_map(function(c) return c.name end,
      vim.lsp.get_clients({ bufnr = 0 })), ", "), require("inline_agent").status(), "", "Tool paths" }
  for _, tool in ipairs({ "git", "rg", "fd", "lazygit", "chafa", "zoxide", "nil", "nixfmt", "clangd",
      "clang-format", "basedpyright-langserver", "ruff", "swift", "sourcekit-lsp",
      "gopls", "rust-analyzer", "typescript-language-server", "bash-language-server" }) do
    local path = fn.exepath(tool)
    table.insert(lines, tool .. "   " .. (path ~= "" and path or "unavailable"))
  end
  M.float("Project health · q closes", lines)
end

function M.setup()
  local notify = vim.notify
  vim.notify = function(msg, level, opts)
    local name = ({ "DEBUG", "INFO", "WARN", "ERROR" })[level or vim.log.levels.INFO] or "LOG"
    table.insert(history, 1, os.date("%H:%M:%S ") .. name .. "  " .. tostring(msg):gsub("[\r\n]+", " "))
    history[101] = nil
    return notify(msg, level, opts)
  end
  vim.filetype.add({ pattern = {
    [".*"] = { function(_, buf)
      if buf and vim.b[buf].large_file then return "bigfile" end
    end, { priority = 10000 } },
  } })
  api.nvim_create_autocmd("BufReadPre", { callback = function(ev)
    local stat = vim.uv.fs_stat(ev.file)
    if stat and stat.size > 1024 * 1024 then
      local b = vim.b[ev.buf]
      b.large_file, b.codex_disable, b.copilot_enabled = true, true, false
      b.miniindentscope_disable, b.render_markdown = true, false
      vim.bo[ev.buf].syntax = "OFF"
    end
  end })
  api.nvim_create_autocmd("BufReadPost", { callback = function(ev)
    if vim.b[ev.buf].large_file then
      vim.treesitter.stop(ev.buf)
      vim.opt_local.spell = false
      require("cmp").setup.buffer({ enabled = false })
    else
      require("guess-indent").set_from_buffer(ev.buf, true, true)
    end
  end })
  api.nvim_create_autocmd("BufWritePre", { callback = function(ev)
    if project.get("format", false) and not vim.b[ev.buf].large_file and vim.bo[ev.buf].buftype == ""
        and not project.external() then
      require("conform").format({ bufnr = ev.buf, timeout_ms = 1200 })
    end
  end })
  vim.diagnostic.config({ virtual_text = false })
  api.nvim_create_autocmd({ "DiagnosticChanged", "CursorMoved", "InsertEnter", "InsertLeave", "BufEnter" },
    { callback = function(ev) if ev.buf == api.nvim_get_current_buf() then M.diagnostics() end end })
  api.nvim_create_autocmd("BufLeave", { callback = function(ev) api.nvim_buf_clear_namespace(ev.buf, ns, 0, -1) end })
  for cmd, key in pairs({ DiagnosticLines = "lines", FormatOnSave = "format" }) do
    api.nvim_create_user_command(cmd, function()
      local enabled = not project.get(key, key == "lines")
      project.set(key, enabled)
      M.diagnostics()
      vim.notify(cmd .. (enabled and " enabled" or " disabled"))
    end, {})
  end
  api.nvim_create_user_command("ProjectHealth", M.health, {})
  api.nvim_create_user_command("NotificationHistory", M.notifications, {})
  require("guess-indent").setup({ auto_cmd = false })
  require("mini.splitjoin").setup()
  require("mini.surround").setup()
  -- A pause before which-key attaches must not substitute the selection.
  vim.keymap.set({ "n", "x" }, "s", "<Nop>")
  require("mini.indentscope").setup({ draw = { animation = require("mini.indentscope").gen_animation.none() } })
  require("colorizer").setup({ filetypes = { "css", "html", "lua", "nix", "javascript", "typescript", "json", "swift" } })
  require("which-key").setup({
    delay = 300,
    triggers = {
      { "<leader>", mode = { "n", "x" } },
      { "s", mode = { "n", "x" } },
    },
  })
  require("which-key").add({
    { "<leader>a", group = "Intelligence" }, { "<leader>c", group = "Code" },
    { "<leader>e", group = "Diagnostics" }, { "<leader>f", group = "Find" },
    { "<leader>g", group = "Git" }, { "<leader>h", group = "Harpoon" },
    { "<leader>r", group = "Run" }, { "<leader>s", group = "Search" },
    { "<leader>t", group = "Tabs" }, { "<leader>u", group = "Interface" },
  })
  -- Use additional servers from the user's development shell when present.
  for server, tool in pairs({ gopls = "gopls", rust_analyzer = "rust-analyzer",
    ts_ls = "typescript-language-server", bashls = "bash-language-server", yamlls = "yaml-language-server" }) do
    if fn.executable(tool) == 1 then
      require("lspconfig")[server].setup({ capabilities = require("cmp_nvim_lsp").default_capabilities() })
    end
  end
end
return M
