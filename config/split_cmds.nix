{
  extraFiles."lua/panes.lua".source = ./panes.lua;
  extraConfigLuaPost = ''require("panes").setup()'';
  opts = {
    splitbelow = true;
    splitright = true;
  };
}
