{
  extraFiles."lua/inline_agent.lua".source = ./inline_agent.lua;

  keymaps = [
    {
      mode = "n";
      key = "<leader>ar";
      action = "<cmd>lua require('inline_agent').request(true)<cr>";
      options.desc = "Suggest a name and confirm LSP rename";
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
