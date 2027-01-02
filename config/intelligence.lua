local agent = require("inline_agent")
local ide = require("codex_ide")
local M = {}

local function provider()
  return ({ codex = "Codex", claude = "Claude" })[vim.env.NVIM_AGENT] or "off"
end

local function auto_state()
  if vim.g.loaded_copilot then
    return "Copilot", vim.g.copilot_enabled ~= 0 and vim.g.copilot_enabled ~= false
  end
  return "Codex", agent.auto_enabled()
end

function M.toggle_auto()
  if vim.g.local_trial then return require("cursortab").toggle() end
  local name, on = auto_state()
  if name == "Copilot" then
    vim.cmd(on and "Copilot disable" or "Copilot enable")
    vim.notify("Copilot predictions " .. (on and "off" or "on"))
  elseif not on and provider() ~= "Codex" then
    vim.notify("Choose Codex in Space ai before enabling predictions", vim.log.levels.WARN)
  else
    vim.cmd(on and "CodexAuto off" or "CodexAuto on")
  end
end

function M.toggle_ide()
  vim.cmd(ide.root() and "CodexIDE off" or "CodexIDE on")
end

function M.status()
  if vim.g.local_trial then return require("cursortab").status() end
  local name, on = auto_state()
  local lines = {
    "Manual requests · " .. provider(),
    "Automatic predictions · " .. name .. (on and " on" or " off"),
    "Codex IDE · " .. (ide.root() or "off"),
    "This buffer · " .. (vim.b.codex_disable and "excluded from Codex auto and IDE" or "default settings"),
    (vim.g.loaded_copilot and "Next edits · " or "") .. agent.status(),
  }
  vim.notify(table.concat(lines, "\n"))
end

local function toggle_buffer()
  agent.cancel()
  vim.b.codex_disable = not vim.b.codex_disable or nil
  vim.notify(vim.b.codex_disable and "Buffer excluded from Codex auto and IDE"
    or "Buffer follows Codex auto and IDE settings")
end

local function entries(visual)
  local rows = {}
  local function add(group, key, label, run, search)
    rows[#rows + 1] = { group = group, key = key, label = label, run = run, search = search or "" }
  end
  local name, on = auto_state()
  add("Settings", "Space as", "Intelligence status and timings", M.status, "CodexStatus")
  add("Settings", "Space at", "Toggle " .. name .. " predictions · " .. (on and "on" or "off"),
    M.toggle_auto, "automatic toggle " .. (name == "Codex" and "CodexAuto" or "Copilot enable disable"))
  if vim.g.loaded_copilot then
    local enabled = agent.auto_enabled()
    add("Settings", "", "Toggle Codex next edits · " .. (enabled and "on" or "off"),
      function() vim.cmd(enabled and "CodexAuto off" or "CodexAuto on") end, "CodexAuto")
  end
  add("Settings", "Space ad", "Toggle Codex IDE sharing · " .. (ide.root() and "on" or "off"),
    M.toggle_ide, "CodexIDE /ide context toggle")
  add("Settings", "", vim.b.codex_disable and "Restore buffer to Codex auto and IDE" or "Exclude buffer from Codex auto and IDE",
    toggle_buffer, "privacy codex_disable")
  for _, option in ipairs({ "Codex", "Claude", "off" }) do
    local id = option ~= "off" and option:lower() or nil
    local suffix = option == provider() and " · selected" or ""
    if id and vim.fn.executable(id) == 0 then suffix = suffix .. " · missing CLI" end
    add("Provider", "", "Manual requests · " .. option .. suffix,
      function() agent.set_provider(id) end, "switch NVIM_AGENT")
  end

  add("Normal", "Space an", "Predict next edit", function() agent.request("next") end)
  add("Normal", "Space af", "Fix diagnostic on current line", agent.fix)
  add("Normal", "Space ar", "Suggest a name and confirm rename", function() agent.request("rename") end)
  add("Visual", "Space ae", "Rewrite selected text", visual and function()
    vim.cmd("normal! gv")
    agent.rewrite()
  end or nil)

  add("Insert", "Ctrl-x Ctrl-a", "Request inline AI completion")
  add("Insert", "Tab", "Accept AI suggestion")
  add("Insert", "Ctrl-e", "Dismiss AI suggestion")
  add("Review", "Space aa / Tab", "Jump to or apply edit")
  add("Review", "Space ax", "Cancel request or reject edit")

  for _, cmd in ipairs({ "status", "setup", "panel" }) do
    local command = "Copilot " .. cmd
    add("Copilot", ":" .. command, vim.g.loaded_copilot and "GitHub Copilot" or "Requires .#copilot",
      vim.g.loaded_copilot and function() vim.cmd(command) end or nil)
  end
  add("Copilot", ":Copilot signout", "Disconnect GitHub account")
  add("Insert", "Alt-Right", "Copilot · accept word")
  add("Insert", "Ctrl-Alt-Right", "Copilot · accept line")
  add("Insert", "Alt-] / Alt-[", "Copilot · cycle suggestions")
  add("Insert", "Alt-\\", "Copilot · request suggestion")
  add("Insert", "Ctrl-]", "Copilot · dismiss suggestion")
  return rows
end

local function open()
  if vim.g.local_trial then return require("local_trial").menu() end
  local actions = require("telescope.actions")
  local state = require("telescope.actions.state")
  local display = require("telescope.pickers.entry_display").create({
    separator = "  ", items = { { width = 17 }, { width = 9 }, { remaining = true } },
  })
  local visual = vim.fn.mode():match("[vV\22]") ~= nil
  if visual then vim.cmd("normal! " .. string.char(27)) end
  local buf = vim.api.nvim_get_current_buf()
  local opts = require("telescope.themes").get_dropdown({
    prompt_title = "Intelligence  ·  " .. (provider() == "off" and "Manual requests off" or provider()),
    results_title = "Enter to run  ·  dim keys are reference only",
    layout_config = { width = math.min(82, vim.o.columns - 2), height = 0.8 },
    previewer = false, cache_picker = false,
  })
  require("telescope.pickers").new(opts, {
    finder = require("telescope.finders").new_table({
      results = entries(visual),
      entry_maker = function(row)
        return {
          value = row, ordinal = table.concat({ row.group, row.key, row.label, row.search }, " "),
          display = function()
            return display({
              { row.key ~= "" and row.key or "Enter", row.run and "Special" or "Comment" },
              { row.group, "Type" }, row.label,
            })
          end,
        }
      end,
    }),
    sorter = require("telescope.config").values.generic_sorter(opts),
    attach_mappings = function(prompt)
      actions.select_default:replace(function()
        local selected = state.get_selected_entry()
        if not selected then return end
        local row = selected.value
        actions.close(prompt)
        vim.schedule(function()
          if vim.api.nvim_get_current_buf() ~= buf then return end
          if row.run then return row.run() end
          vim.notify(row.group .. " · " .. row.key .. " · " .. row.label)
        end)
      end)
      return true
    end,
  }):find()
end

vim.api.nvim_create_user_command("Intelligence", open, { desc = "Search AI settings and shortcuts" })
return M
