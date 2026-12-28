{ pkgs, ... }:
{
  extraPackages = with pkgs; [
    ripgrep fd lazygit chafa nixfmt-rfc-style clang-tools
  ];
  extraPlugins = with pkgs.vimPlugins; [
    mini-nvim guess-indent-nvim which-key-nvim zen-mode-nvim nvim-colorizer-lua
    diffview-nvim neotest neotest-python neotest-go nvim-nio
  ];
  extraFiles = {
    "lua/projects.lua".source = ./projects.lua;
    "lua/workbench.lua".source = ./workbench.lua;
    "lua/actions.lua".source = ./actions.lua;
    "lua/checks.lua".source = ./checks.lua;
    "lua/review.lua".source = ./review.lua;
  };
  extraConfigLuaPost = ''
    require("projects").setup()
    require("workbench").setup()
    require("actions").setup()
  '';
  plugins = {
    lualine.settings.sections.lualine_c = [
      { __raw = "function() return require('projects').label() end"; }
      "filename"
    ];
    treesitter-textobjects = {
      enable = true;
      select = {
        enable = true;
        lookahead = true;
        keymaps = {
          af = "@function.outer"; "if" = "@function.inner";
          ac = "@class.outer"; ic = "@class.inner";
          aa = "@parameter.outer"; ia = "@parameter.inner";
        };
      };
      move = {
        enable = true;
        gotoNextStart = { "]f" = "@function.outer"; "]a" = "@parameter.inner"; };
        gotoPreviousStart = { "[f" = "@function.outer"; "[a" = "@parameter.inner"; };
      };
      swap = {
        enable = true;
        swapNext = { "<leader>>" = "@parameter.inner"; };
        swapPrevious = { "<leader><lt>" = "@parameter.inner"; };
      };
    };
  };
}
