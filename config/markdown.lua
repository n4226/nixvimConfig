-- Follow the inline Markdown links used in README.md and MANUAL.md.
local function target_at_cursor()
  local col = vim.fn.col(".")
  for first, target, last in vim.api.nvim_get_current_line():gmatch("()%b[](%b())()") do
    if first <= col and col < last then return target:sub(2, -2) end
  end
end

local function follow()
  local target = target_at_cursor()
  if not target then return vim.cmd.normal({ "gf", bang = true }) end
  if target:match("^https?://") then
    local _, err = vim.ui.open(target)
    if err then vim.notify(err, vim.log.levels.WARN) end
    return
  end

  local path, anchor = target:match("^([^#]*)#?(.*)$")
  local same_file = true
  if path ~= "" then
    local file = path
    if not path:match("^/") then file = vim.fn.expand("%:p:h") .. "/" .. path end
    file = vim.fs.normalize(file)
    if vim.fn.filereadable(file) == 0 then
      return vim.notify("File not found: " .. path, vim.log.levels.WARN)
    end
    same_file = file == vim.api.nvim_buf_get_name(0)
    if not same_file then vim.cmd.edit(vim.fn.fnameescape(file)) end
  end
  if anchor == "" then return end

  for row, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local heading = line:match("^#+%s+(.+)$")
    if heading and vim.trim(heading):lower():gsub("[^%w_ -]", ""):gsub(" ", "-") == anchor then
      -- :edit already saved a jump for a cross-file link. Avoid a second jump.
      if same_file then vim.cmd("normal! m'") end
      vim.api.nvim_win_set_cursor(0, { row, 0 })
      vim.cmd("normal! zvzz")
      return
    end
  end
  vim.notify("Heading not found: #" .. anchor, vim.log.levels.WARN)
end

vim.keymap.set("n", "gf", follow, { buffer = true, desc = "Follow Markdown link or file" })
vim.keymap.set("n", "<leader>mr", "<Cmd>RenderMarkdown toggle<CR>", {
  buffer = true, desc = "Toggle Markdown rendering for this session",
})
vim.b.undo_ftplugin = (vim.b.undo_ftplugin or "")
  .. "|silent! nunmap <buffer> gf|silent! nunmap <buffer> <leader>mr"
