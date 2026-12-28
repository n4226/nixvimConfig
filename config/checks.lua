local M = {}
local project = require("projects")
local test
local function neotest()
  if test then return test end
  test = require("neotest")
  test.setup({
    adapters = {
      require("neotest-python")({
        python = function(root)
          local python = root .. "/.venv/bin/python"
          if vim.fn.executable(python) == 1 then return python end
          return vim.env.VIRTUAL_ENV and vim.env.VIRTUAL_ENV .. "/bin/python" or "python3"
        end,
      }),
      require("neotest-go")({}),
    },
    discovery = { enabled = true, filter_dir = function(name)
      return not vim.tbl_contains({ ".venv", ".git", ".build", "node_modules", "vendor", "target" }, name)
    end },
    quickfix = { open = false },
    output = { open_on_run = false },
  })
  return test
end

local native = {
  swift = { "swift", "test" }, nix = { "nix", "flake", "check" },
  rust = { "cargo", "test" }, cpp = { "ctest", "--output-on-failure" },
}
native.c = native.cpp

local function run(argv, cwd)
  if vim.fn.executable(argv[1]) == 0 then return vim.notify("Missing " .. argv[1]) end
  local title = table.concat(argv, " ")
  vim.notify("Running " .. title)
  vim.system(argv, { cwd = cwd, text = true }, vim.schedule_wrap(function(r)
    if project.root and not vim.startswith(cwd .. "/", project.root .. "/") then return end
    local lines = vim.split((r.stdout or "") .. "\n" .. (r.stderr or ""), "\n")
    table.insert(lines, 1, "Entering directory '" .. cwd .. "'")
    vim.fn.setqflist({}, " ", { title = title, lines = lines, efm = "%DEntering directory '%f',%f:%l:%c: %m,%f:%l: %m,%+G%.%#" })
    vim.notify(title .. (r.code == 0 and " passed" or " failed · see quickfix"),
      r.code == 0 and vim.log.levels.INFO or vim.log.levels.WARN)
  end))
end

function M.check()
  if not project.root then return vim.notify("Select a project first") end
  local ft = vim.bo.filetype
  if ft == "python" then return run({ "basedpyright", project.root }, project.root) end
  if ft == "go" then return run({ "go", "test", "./..." }, project.root) end
  if native[ft] then return run(native[ft], project.root) end
  vim.notify("No project check for this filetype")
end

function M.run(scope)
  if project.external() then return vim.notify("File outside active project") end
  local ft, path, root = vim.bo.filetype, vim.api.nvim_buf_get_name(0), project.package()
  if scope == "last" then
    local previous = project.get("test")
    if not previous then return vim.notify("No test in this project yet") end
    ft, path, root, scope = previous.ft, previous.path, previous.root, previous.scope
    if previous.line and vim.fn.filereadable(path) == 1 then
      vim.cmd.edit(vim.fn.fnameescape(path))
      vim.fn.cursor(previous.line, 1)
    end
  end
  local target = { scope = scope, ft = ft, path = path, root = root }
  if native[ft] then
    if not root then return vim.notify("Select a package first") end
    if scope ~= "package" then return vim.notify("Use Space ra for package tests in " .. ft) end
    project.set("test", target)
    return run(native[ft], root)
  end
  if ft ~= "python" and ft ~= "go" then return vim.notify("No Neotest adapter for " .. ft) end
  if scope == "package" and not root then return vim.notify("No active package") end
  if scope == "nearest" then target.line = vim.fn.line(".") end
  project.set("test", target)
  local args = { cwd = root }
  if scope == "package" then args[1] = root elseif scope == "file" then args[1] = path end
  neotest().run.run(args)
end

function M.summary() neotest().summary.toggle() end
function M.output() neotest().output.open({ enter = true }) end
function M.watch() neotest().watch.toggle(vim.api.nvim_buf_get_name(0)) end
return M
