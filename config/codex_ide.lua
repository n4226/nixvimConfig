-- Codex TUI /ide, protocol v0 (codex-rs/tui/src/ide_context/ipc.rs).
-- Each prompt opens a connection for one length-prefixed JSON request.
local api, fn, uv = vim.api, vim.fn, vim.uv
local server, root
local peers = {}

local function position(pos)
  local prefix = fn.getline(pos[2]):sub(1, pos[3] - 1)
  return { line = pos[2] - 1, character = fn.strutf16len(prefix) }
end

local function selection()
  local mode, cursor = fn.mode(), fn.getpos(".")
  if mode ~= "v" and mode ~= "V" and mode ~= "\22" then
    local point = position(cursor)
    return { start = point, ["end"] = point }, ""
  end

  local first, last = fn.getpos("v"), cursor
  if first[2] > last[2] or (first[2] == last[2] and first[3] > last[3]) then
    first, last = last, first
  end
  -- Read the live selection, never the marks left by a previous Visual edit.
  local lines = fn.getregion(first, last, { type = mode, exclusive = vim.o.selection == "exclusive" })
  local text = table.concat(lines, "\n")
  if mode == "V" then first[3] = 1 end
  if mode == "\22" then first[3] = math.min(first[3], last[3]) end
  local start = position(first)
  local finish = { line = first[2] + #lines - 2, character = fn.strutf16len(lines[#lines] or "") }
  if #lines == 1 or mode == "\22" then finish.character = finish.character + start.character end
  return { start = start, ["end"] = finish }, #text <= 16000 and text or ""
end

local function project_file(buf)
  local bo = vim.bo[buf]
  if not bo.buflisted or bo.buftype ~= "" or vim.b[buf].codex_disable then return end
  local name = api.nvim_buf_get_name(buf)
  if name == "" or fn.fnamemodify(name, ":t"):match("^%.env") then return end
  local path = uv.fs_realpath(name)
  if not path or not vim.startswith(path, root .. "/") then return end
  local label = fn.fnamemodify(path, ":t")
  if not label:match("^%.env") then return { label = label, path = path:sub(#root + 2) } end
end

local function context()
  local ctx = { openTabs = {} }
  local current = api.nvim_get_current_buf()
  for _, buf in ipairs(api.nvim_list_bufs()) do
    local file = api.nvim_buf_is_loaded(buf) and project_file(buf)
    if file then
      table.insert(ctx.openTabs, file)
      if buf == current then
        ctx.activeFile = vim.deepcopy(file)
        ctx.activeFile.selection, ctx.activeFile.activeSelectionContent = selection()
      end
    end
  end
  return ctx
end

local function answer(payload)
  local req = vim.json.decode(payload)
  if type(req) ~= "table" or req.type ~= "request" or req.method ~= "ide-context"
    or req.version ~= 0 or type(req.requestId) ~= "string" then return end
  local reply = { type = "response", requestId = req.requestId }
  local workspace = type(req.params) == "table" and req.params.workspaceRoot
  if type(workspace) == "string" and uv.fs_realpath(workspace) == root then
    reply.resultType, reply.result = "success", { ideContext = context() }
  else
    reply.resultType, reply.error = "error", "no-client-found"
  end
  return vim.json.encode(reply)
end

local function close(peer)
  if not peers[peer] then return end
  peers[peer]:close()
  peers[peer] = nil
  peer:close()
end

local function accept(listener)
  local peer = uv.new_pipe(false)
  if not listener:accept(peer) then return peer:close() end
  peers[peer] = uv.new_timer()
  peers[peer]:start(5000, 0, function() close(peer) end)
  local data = ""
  peer:read_start(function(err, chunk)
    if err or not chunk then return close(peer) end
    data = data .. chunk
    if #data < 4 then return end
    local a, b, c, d = data:byte(1, 4)
    local len = a + b * 256 + c * 65536 + d * 16777216
    if len > 65536 then return close(peer) end
    if #data < 4 + len then return end
    peer:read_stop()
    vim.schedule(function()
      if not peers[peer] then return end
      local ok, reply = pcall(answer, data:sub(5, 4 + len))
      if not ok or not reply then return close(peer) end
      local n = #reply
      if n >= 16777216 then return close(peer) end
      local header = string.char(n % 256, math.floor(n / 256) % 256, math.floor(n / 65536) % 256, 0)
      if not peer:write(header .. reply, function() close(peer) end) then close(peer) end
    end)
  end)
end

local function stop()
  for peer in pairs(peers) do close(peer) end
  if server then server:close() end
  server, root = nil, nil
end

local function start()
  local cwd = require("projects").root or uv.fs_realpath(fn.getcwd())
  if not cwd or cwd == "/" or cwd == uv.fs_realpath(fn.expand("~")) then return "Open a project directory first" end
  -- Use the CLI's fallback path so we never take over the desktop app's socket.
  local dir = vim.fs.joinpath(vim.env.TMPDIR or "/tmp", "codex-ipc")
  uv.fs_mkdir(dir, 448) -- 0700
  local stat = uv.fs_lstat(dir)
  if not stat or stat.type ~= "directory" or stat.uid ~= uv.getuid() or stat.mode % 64 ~= 0 then
    return "Expected a private directory owned by you at " .. dir
  end
  local path = dir .. "/ipc-" .. uv.getuid() .. ".sock"
  local listener = uv.new_pipe(false)
  local ok, err = listener:bind(path)
  if ok then
    ok, err = listener:listen(8, function(e)
      if not e and not listener:is_closing() then accept(listener) end
    end)
  end
  if not ok then
    listener:close()
    return "Cannot listen on " .. path .. " (" .. err .. ")"
  end
  server, root = listener, cwd
end

api.nvim_create_autocmd("VimLeavePre", { callback = stop })
api.nvim_create_user_command("CodexIDE", function(opts)
  if opts.args == "on" and not server then
    local err = start()
    if err then return vim.notify(err, vim.log.levels.ERROR) end
  elseif opts.args == "off" then
    stop()
  elseif opts.args ~= "" and opts.args ~= "on" then
    return vim.notify("Use :CodexIDE [on|off]", vim.log.levels.WARN)
  end
  vim.notify(root and ("Codex IDE on for " .. root .. " · use /ide in Codex") or "Codex IDE off")
end, { nargs = "?", complete = function() return { "on", "off" } end })

return { root = function() return root end }
