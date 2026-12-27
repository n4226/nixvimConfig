{
  extraFiles."lua/inline_agent.lua".source = ./inline_agent.lua;

  extraFiles."lua/inline_edit.lua".source = ./inline_edit.lua;
  extraFiles."lua/codex_inline.lua".source = ./codex_inline.lua;
  extraFiles."lua/codex_ide.lua".source = ./codex_ide.lua;
  extraFiles."lua/intelligence.lua".source = ./intelligence.lua;
  extraConfigLuaPost = ''
    require('inline_agent')
    require('codex_ide')
    require('intelligence')
  '';

  keymaps = [
    {
      mode = [ "n" "x" ];
      key = "<leader>ai";
      action = "<cmd>Intelligence<cr>";
      options.desc = "Intelligence settings and shortcuts";
    }
    {
      mode = "n";
      key = "<leader>at";
      action = "<cmd>lua require('intelligence').toggle_auto()<cr>";
      options.desc = "Toggle automatic predictions";
    }
    {
      mode = "n";
      key = "<leader>ad";
      action = "<cmd>lua require('intelligence').toggle_ide()<cr>";
      options.desc = "Toggle Codex IDE context sharing";
    }
    {
      mode = "n";
      key = "<leader>as";
      action = "<cmd>lua require('intelligence').status()<cr>";
      options.desc = "Show Intelligence status";
    }
    {
      mode = "n";
      key = "<leader>ar";
      action = "<cmd>lua require('inline_agent').request('rename')<cr>";
      options.desc = "Suggest a name and confirm LSP rename";
    }
    {
      mode = "x";
      key = "<leader>ae";
      action = "<cmd>lua require('inline_agent').rewrite()<cr>";
      options.desc = "Rewrite selection with review";
    }
    {
      mode = "n";
      key = "<leader>af";
      action = "<cmd>lua require('inline_agent').fix()<cr>";
      options.desc = "Propose a fix for the current diagnostic";
    }
    {
      mode = "n";
      key = "<leader>an";
      action = "<cmd>lua require('inline_agent').request('next')<cr>";
      options.desc = "Predict the next nearby edit";
    }
    {
      mode = "n";
      key = "<leader>aa";
      action = "<cmd>lua require('inline_agent').accept()<cr>";
      options.desc = "Jump to or apply a suggested edit";
    }
    {
      mode = "n";
      key = "<leader>ax";
      action = "<cmd>lua require('inline_agent').cancel()<cr>";
      options.desc = "Cancel or dismiss an inline edit";
    }
    {
      # Share a location without sending keys to another pane.
      mode = [ "n" "x" ];
      key = "<leader>cy";
      options.desc = "Copy file and lines for an agent";
      action.__raw = ''
        function()
          local path = vim.fn.expand("%:.")
          if path == "" or vim.bo.buftype ~= "" then
            return vim.notify("Open a file first", vim.log.levels.WARN)
          end
          local first, last = vim.fn.line("."), vim.fn.line(".")
          if vim.fn.mode():match("[vV\22]") then
            local anchor = vim.fn.line("v")
            first, last = math.min(first, anchor), math.max(last, anchor)
          end
          local ref = path .. ":" .. first .. (last > first and "-" .. last or "")
          vim.fn.setreg('"', ref)
          if vim.env.TMUX and vim.fn.executable("tmux") == 1 then
            local result = vim.system({ "tmux", "load-buffer", "-" }, { stdin = ref }):wait(1000)
            if result.code ~= 0 then
              return vim.notify("Copied in Neovim only. tmux load-buffer failed.", vim.log.levels.WARN)
            end
          end
          vim.notify("Copied " .. ref)
        end
      '';
    }
  ];
}
