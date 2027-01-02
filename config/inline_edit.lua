-- Capture exact UTF-8 byte ranges and preview replacements without editing the buffer.
local M = {}
local api = vim.api

local function line(row)
  return api.nvim_buf_get_lines(0, row, row + 1, false)[1]
end

local function whole(first, last)
  return { first, 0, last, #line(last) }
end

function M.selection()
  local mode = vim.fn.mode()
  if mode ~= "v" and mode ~= "V" then return end
  local a, b = vim.fn.getpos("v"), vim.fn.getpos(".")
  if a[2] > b[2] or (a[2] == b[2] and a[3] > b[3]) then a, b = b, a end
  local first, last = a[2] - 1, b[2] - 1
  if mode == "V" then return whole(first, last) end
  local text = line(last)
  local col = math.min(#text, b[3] - 1)
  if vim.o.selection ~= "exclusive" then
    col = col + #vim.fn.strcharpart(text:sub(col + 1), 0, 1)
  end
  return { first, math.min(#line(first), a[3] - 1), last, col }
end

function M.diagnostic()
  local row = api.nvim_win_get_cursor(0)[1] - 1
  local best
  for _, d in ipairs(vim.diagnostic.get(0, { lnum = row })) do
    if not best or d.severity < best.severity then best = d end
  end
  if not best then return end
  return whole(row, math.min(best.end_lnum or row, api.nvim_buf_line_count(0) - 1)), best.message
end

function M.text(range)
  return table.concat(api.nvim_buf_get_text(0, range[1], range[2], range[3], range[4], {}), "\n")
end

function M.next_range(req, text)
  local ok, data = pcall(vim.json.decode, text)
  if not ok or type(data) ~= "table" or type(data.line) ~= "number"
      or data.line % 1 ~= 0 or type(data.before) ~= "string" or type(data.after) ~= "string"
      or data.before == "" or vim.trim(data.after) == "" then return end
  local first = data.line - 1
  local last = first + #vim.split(data.before, "\n", { plain = true }) - 1
  if first < req.first or last > req.last or last - first >= 8 then return end
  local range = whole(first, last)
  if M.text(range) ~= data.before then return end
  return range, data.after
end

local function show_hint(req)
  local hint = ("L%d · %s %s · Space ax reject"):format(req.range[1] + 1,
    req.tab and "Tab" or "Space aa", req.pos[1] == req.range[1] + 1 and "apply" or "jump")
  if vim.fn.strdisplaywidth(hint) < vim.v.echospace then
    api.nvim_echo({ { hint, "ModeMsg" } }, false, {})
  end
end

function M.preview(req, ns, text, accept)
  if req.kind == "next" then req.range, text = M.next_range(req, text) end
  if not req.range or not text or text == M.text(req.range) then return false end
  local first, col, last, stop = unpack(req.range)
  req.lines = vim.split(text, "\n", { plain = true })
  if #req.lines > 40 then return false end
  local replacement = vim.deepcopy(req.lines)
  replacement[1] = line(first):sub(1, col) .. replacement[1]
  replacement[#replacement] = replacement[#replacement] .. line(last):sub(stop + 1)
  local additions = {}
  for _, new in ipairs(replacement) do table.insert(additions, { { "+ " .. new, "DiffAdd" } }) end
  api.nvim_buf_set_extmark(req.buf, ns, first, 0, {
    end_row = last + 1, end_col = 0, hl_group = "DiffDelete", hl_eol = true,
  })
  api.nvim_buf_set_extmark(req.buf, ns, last, 0, { virt_lines = additions })
  -- Never overwrite a user's existing Normal-mode Tab mapping.
  local mapping = vim.fn.maparg("<Tab>", "n", false, true)
  if (vim.tbl_isempty(mapping) and vim.fn.maparg("<C-i>", "n") == "")
      or (vim.g.local_trial and mapping.desc == "Accept prediction or jump" and mapping.buffer == 0) then
    vim.keymap.set("n", "<Tab>", accept, { buffer = req.buf, desc = "Review inline edit" })
    req.tab = true
  end
  show_hint(req)
  return true
end

function M.apply(req, clear)
  local first, col, last, stop = unpack(req.range)
  if req.pos[1] ~= first + 1 then
    api.nvim_win_set_cursor(0, { first + 1, col })
    req.pos = api.nvim_win_get_cursor(0)
    vim.cmd("normal! zvzz")
    show_hint(req)
    return
  end
  clear()
  api.nvim_buf_set_text(0, first, col, last, stop, req.lines)
  api.nvim_win_set_cursor(0, { first + 1, math.min(col, #line(first)) })
end

return M
