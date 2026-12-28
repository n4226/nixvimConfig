-- Decode the SGR attributes emitted by tmux capture-pane -e. Keep escape
-- sequences out of the text that Vim searches, selects and copies.
local api = vim.api
local ns = api.nvim_create_namespace("scrollback_colors")

-- Ghostty's Elementary palette, followed by the xterm cube and grays.
local palette = {
  [0] = 0x242424, 0xd71c15, 0x5aa513, 0xfdb40c, 0x134899, 0xe40038, 0x2595e1, 0xefefef,
  0x4b4b4b, 0xfc1c18, 0x6bc219, 0xfec80e, 0x0955ff, 0xfb0050, 0x3ea8fc, 0x8c00ec,
}
local function level(n)
  return n == 0 and 0 or 55 + n * 40
end
for i = 0, 215 do
  palette[i + 16] = level(math.floor(i / 36)) * 65536 + level(math.floor(i / 6) % 6) * 256 + level(i % 6)
end
for i = 0, 23 do palette[i + 232] = (8 + 10 * i) * 0x010101 end

local on = { [1] = "bold", [3] = "italic", [4] = "underline", [7] = "reverse", [9] = "strikethrough" }
local off = { [22] = "bold", [23] = "italic", [24] = "underline", [27] = "reverse", [29] = "strikethrough" }
local function apply(style, codes)
  local next_code = codes:gmatch("%d+")
  for code in next_code do
    local n = tonumber(code)
    if n == 0 then style = {}
    elseif on[n] then style[on[n]] = true
    elseif off[n] then style[off[n]] = nil
    elseif n == 39 then style.fg = nil
    elseif n == 49 then style.bg = nil
    elseif n >= 30 and n <= 37 then style.fg = palette[n - 30]
    elseif n >= 40 and n <= 47 then style.bg = palette[n - 40]
    elseif n >= 90 and n <= 97 then style.fg = palette[n - 90 + 8]
    elseif n >= 100 and n <= 107 then style.bg = palette[n - 100 + 8]
    elseif n == 38 or n == 48 or n == 58 then
      local key = n == 38 and "fg" or n == 48 and "bg" or "sp"
      local kind = next_code()
      if kind == "5" then
        style[key] = palette[tonumber(next_code() or "")]
      elseif kind == "2" then
        local r, g, b = tonumber(next_code() or ""), tonumber(next_code() or ""), tonumber(next_code() or "")
        if b and r < 256 and g < 256 and b < 256 then style[key] = r * 65536 + g * 256 + b end
      end
    end
  end
  return style
end

return function()
  local lines = api.nvim_buf_get_lines(0, 0, -1, false)
  local spans, groups, style = {}, {}, {}
  local function highlight(row, start, stop)
    if not next(style) or stop <= start then return end
    local key = vim.json.encode(style)
    if not groups[key] then
      local group = "Scrollback" .. (#spans + 1)
      api.nvim_set_hl(0, group, style)
      groups[key] = group
    end
    spans[#spans + 1] = { groups[key], row - 1, start, stop }
  end

  local changed = false
  for row, line in ipairs(lines) do
    if line:find("\27", 1, true) then
      changed = true
      -- Strip hyperlink targets. Only the visible link label is pane text.
      line = line:gsub("\27%]8;.-\27\\", "")
      local start, removed = 0, 0
      line = line:gsub("()\27%[([%d;:]*)m()", function(first, codes, after)
        local stop = first - removed - 1
        highlight(row, start, stop)
        start, removed = stop, removed + after - first
        style = apply(style, codes == "" and "0" or codes)
        return ""
      end)
      lines[row] = line
      highlight(row, start, #line)
    elseif next(style) then
      highlight(row, 0, #line)
    end
  end
  if not changed then return end
  vim.bo.modifiable = true
  api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.bo.modifiable = false
  for _, span in ipairs(spans) do
    api.nvim_buf_add_highlight(0, ns, unpack(span))
  end
end
