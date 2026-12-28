-- A stable editing root and a separate package boundary for each file.
local M = {}
local api, fn, uv = vim.api, vim.fn, vim.uv
local base = fn.stdpath("state") .. "/projects/"
local home, launch = uv.fs_realpath(fn.expand("~")), uv.cwd()
local temp = uv.fs_realpath(uv.os_tmpdir())
local markers = {
  python = { "pyproject.toml", "setup.py" }, swift = { "Package.swift" },
  cpp = { "CMakeLists.txt", "compile_commands.json" }, nix = { "flake.nix" },
  go = { "go.mod", "go.work" }, rust = { "Cargo.toml" }, zig = { "build.zig" },
  javascript = { "package.json" },
}
local aliases = { c = "cpp", typescript = "javascript", typescriptreact = "javascript", javascriptreact = "javascript" }
local state, cache, temporary = {}, {}, false

local function real(path)
  return uv.fs_realpath(path) or vim.fs.normalize(fn.fnamemodify(path, ":p"))
end

local function directory(path)
  if path and path:match("^%w+://") then return nil end
  if not path or path == "" then return uv.cwd() end
  path = real(path)
  return fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
end

local function current_dir()
  if vim.bo.filetype == "oil" then return require("oil").get_current_dir() end
  return directory(api.nvim_buf_get_name(0))
end

local function dir(root)
  return base .. (root and fn.sha256(root) or "general")
end

local function read(path)
  if fn.filereadable(path) == 0 then return {} end
  local ok, data = pcall(function() return vim.json.decode(table.concat(fn.readfile(path), "\n")) end)
  return ok and type(data) == "table" and data or {}
end

local function saved(root)
  return read(dir(root) .. "/state.json")
end

local function persist()
  if temporary or not M.root then return end
  local path = dir(M.root)
  fn.mkdir(path, "p", 448)
  local tmp = path .. "/state." .. fn.getpid()
  state.time = os.time()
  if fn.writefile({ vim.json.encode(state) }, tmp) == 0 then
    assert(uv.fs_rename(tmp, path .. "/state.json"))
  end
end

local function contains(root, path)
  return root and path and (path == root or vim.startswith(path, root .. "/"))
end

function M.external()
  local name = api.nvim_buf_get_name(0)
  return M.root and vim.bo.buftype == "" and name ~= "" and not contains(M.root, real(name))
end

local function has(path, ft)
  for _, marker in ipairs(markers[ft] or {}) do
    if uv.fs_stat(path .. "/" .. marker) then return true end
  end
  if ft == "swift" then
    for name in vim.fs.dir(path) do
      if name:match("%.xcodeproj$") or name:match("%.xcworkspace$") then return true end
    end
  end
end

function M.detect(path)
  local candidate, git
  path = directory(path)
  while path and path:sub(1, 1) == "/" and path ~= "/" and path ~= home and path ~= temp and path ~= "/tmp" do
    if saved(path).manual then return path end
    if not git and uv.fs_stat(path .. "/.git") then git = path end
    if not git and not candidate then
      for ft in pairs(markers) do
        if has(path, ft) then candidate = path break end
      end
    end
    path = vim.fs.dirname(path)
  end
  return git or candidate
end

function M.package()
  if M.external() then return end
  local path, ft = current_dir(), aliases[vim.bo.filetype] or vim.bo.filetype
  if not M.root or not contains(M.root, path) then return M.root end
  local key = path .. "/" .. ft
  if cache[key] then return cache[key] end
  while path and path ~= "/" and path ~= M.root and not has(path, ft) do path = vim.fs.dirname(path) end
  cache[key] = path
  return path
end

function M.label()
  if not M.root then return "" end
  local name = api.nvim_buf_get_name(0)
  local outside = vim.bo.buftype == "" and name ~= "" and not contains(M.root, name)
  return vim.fs.basename(M.root):gsub("%%", "%%%%") .. (outside and " [external]" or "")
end

function M.get(key, fallback)
  if state[key] ~= nil then return state[key] end
  return fallback
end

function M.set(key, value)
  state[key] = value
  persist()
end

local function remember()
  if not M.root or vim.bo.buftype ~= "" or not vim.bo.buflisted or vim.b.large_file then return end
  local path = uv.fs_realpath(api.nvim_buf_get_name(0))
  if path and contains(M.root, path) and fn.filereadable(path) == 1 then state.last = path end
end

function M.activate(root, manual, transient)
  if root then
    root = uv.fs_realpath(root)
    if not root or root == "/" or root == home or root == temp or root == "/tmp" or fn.isdirectory(root) ~= 1 then
      vim.notify("Choose a project directory below / or home", vim.log.levels.WARN)
      return false
    end
  end
  if root ~= M.root then
    remember()
    require("inline_agent").cancel()
    if require("codex_ide").root() then vim.cmd("CodexIDE off") end
    if M.initialized and require("inline_agent").auto_enabled() then vim.cmd("CodexAuto off") end
  end
  persist()
  M.root, cache, temporary = root, {}, transient
  state = root and saved(root) or {}
  state.root, state.manual = root, manual or state.manual
  -- Harpoon v1 and :CodexIDE both key their state by the working directory.
  if root or M.initialized then
    vim.cmd.cd(fn.fnameescape(root or launch))
  end
  persist()
  vim.cmd.redrawstatus()
  return true
end

function M.open(root)
  local dirty = vim.tbl_filter(function(buf)
    local kind = vim.bo[buf.bufnr].buftype
    return kind == "" or kind == "acwrite"
  end, fn.getbufinfo({ bufmodified = 1 }))
  if #dirty > 0 then
    local choice = fn.confirm("Modified buffers", "&Keep open\n&Save all\n&Cancel", 3)
    if choice == 2 then
      vim.cmd.wall()
    elseif choice ~= 1 then
      return
    end
  end
  if not M.activate(root) then return end
  local file = state.last and uv.fs_realpath(state.last)
  if file and contains(M.root, file) and fn.filereadable(file) == 1 then
    vim.cmd.edit(fn.fnameescape(file))
  else
    require("oil").open(M.root)
  end
end

local function picker(extra)
  local items, seen = {}, {}
  for _, file in ipairs(fn.glob(base .. "*/state.json", false, true)) do
    local item = read(file)
    if item.root and fn.isdirectory(item.root) == 1 then
      table.insert(items, item)
      seen[item.root] = true
    end
  end
  table.sort(items, function(a, b)
    if (a.pinned == true) ~= (b.pinned == true) then return a.pinned == true end
    return a.time > b.time
  end)
  for _, path in ipairs(extra) do
    local root = M.detect(path)
    if root and not seen[root] then
      table.insert(items, { root = root })
      seen[root] = true
    end
  end
  local actions = require("telescope.actions")
  require("telescope.pickers").new({}, {
    prompt_title = "Projects",
    finder = require("telescope.finders").new_table({
      results = items,
      entry_maker = function(item)
        return { value = item.root, ordinal = item.root,
          display = (item.pinned and "★ " or "  ") .. fn.fnamemodify(item.root, ":~") }
      end,
    }),
    sorter = require("telescope.config").values.generic_sorter({}),
    attach_mappings = function(buf)
      actions.select_default:replace(function()
        local entry = require("telescope.actions.state").get_selected_entry()
        actions.close(buf)
        if entry then M.open(entry.value) end
      end)
      return true
    end,
  }):find()
end

function M.pick()
  if fn.executable("zoxide") == 0 then return picker({}) end
  vim.system({ "zoxide", "query", "-l" }, { text = true, timeout = 750 }, vim.schedule_wrap(function(result)
    picker(vim.list_slice(vim.split(result.stdout or "", "\n", { trimempty = true }), 1, 40))
  end))
end

function M.scratch()
  local path = dir(M.root)
  fn.mkdir(path, "p", 448)
  local buf = fn.bufadd(path .. "/scratch.md")
  fn.bufload(buf)
  local width, height = math.floor(vim.o.columns * 0.75), math.floor(vim.o.lines * 0.65)
  api.nvim_open_win(buf, true, { relative = "editor", width = width, height = height,
    row = 2, col = math.floor((vim.o.columns - width) / 2), border = "rounded", title = " Scratchpad " })
  vim.keymap.set("n", "q", "<Cmd>update<CR><Cmd>close<CR>", { buffer = buf, desc = "Save and close scratchpad" })
end

function M.setup()
  local cmd = api.nvim_create_user_command
  cmd("Project", M.pick, {})
  cmd("ProjectRoot", function(o)
    if o.args == "" then vim.notify(M.root or "Standalone") return end
    M.activate(vim.fs.normalize(o.args), true, not o.bang)
  end, { nargs = "?", complete = "dir", bang = true })
  cmd("ProjectHere", function(o) M.activate(current_dir(), true, not o.bang) end, { bang = true })
  cmd("ProjectClear", function() M.activate(nil) end, {})
  cmd("ProjectDetect", function() M.activate(M.detect(current_dir())) end, {})
  cmd("ProjectPin", function()
    if not M.root then return vim.notify("No project") end
    temporary = false
    M.set("pinned", not state.pinned)
    vim.notify(state.pinned and "Project pinned" or "Project unpinned")
  end, {})
  cmd("ProjectForget", function()
    if M.root and fn.confirm("Forget preferences and recent entry? Scratchpad is kept.", "&Forget\n&Cancel", 2) == 1 then
      local path = dir(M.root)
      M.activate(nil)
      fn.delete(path .. "/state.json")
    end
  end, {})
  cmd("ProjectSettings", function()
    vim.ui.select({ "Format on save", "Current-line diagnostics", "Pin or unpin" },
      { prompt = "Toggle project preference" }, function(_, i)
        if i then vim.cmd(({ "FormatOnSave", "DiagnosticLines", "ProjectPin" })[i]) end
      end)
  end, {})
  -- Oil can replace argv[0] with an oil:// URI before VimEnter.
  local arg = fn.argv(0)
  local initial = arg ~= "" and arg or launch
  api.nvim_create_autocmd("VimEnter", { once = true, callback = function()
    local path = vim.bo.filetype == "oil" and current_dir() or initial:gsub("^oil://", "")
    M.activate(M.detect(path))
    M.initialized = true
  end })
  api.nvim_create_autocmd("BufLeave", { callback = remember })
  api.nvim_create_autocmd("VimLeavePre", { callback = function() remember() persist() end })
  api.nvim_create_autocmd("BufReadPost", { callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" or ev.buf ~= api.nvim_get_current_buf() then return end
    local mark = api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 1 and mark[1] <= api.nvim_buf_line_count(ev.buf) then
      pcall(api.nvim_win_set_cursor, 0, mark)
    end
  end })
end
return M
