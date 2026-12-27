{ pkgs, lib, ... }:
{
  # Only included in the opt-in package. Use the bundled server, never npx.
  extraPlugins = [
    (pkgs.vimUtils.buildVimPlugin {
      pname = "copilot.vim";
      version = "2026-01-09";
      src = pkgs.fetchFromGitHub {
        owner = "github";
        repo = "copilot.vim";
        rev = "a12fd5672110c8aa7e3c8419e28c96943ca179be";
        hash = "sha256-McrihGscbvt2lqHil3NxHUfgx/IAFDf7tdbBkv4vTK4=";
      };
    })
  ];
  globals = {
    copilot_node_command = [ "${pkgs.nodejs_22}/bin/node" "--experimental-sqlite" ];
    copilot_npx_command = false;
    copilot_no_tab_map = true;
    copilot_filetypes = {
      "*" = false;
      python = true;
      swift = true;
    };
  };
  plugins.cmp.settings.experimental.ghost_text = lib.mkForce false;
}
