{ pkgs, lib, ... }:
let
  # Keep newer build tools and Neovim isolated from the installed packages.
  tools = import (builtins.fetchTree {
    type = "github";
    owner = "NixOS";
    repo = "nixpkgs";
    rev = "46e47a6f836f08efdcdf43976d6344797d294d8a";
    narHash = "sha256-jneF8DHrMAZw1V1/2tugl7R3mVZnvulzS6WQWTnAltw=";
  }) { inherit (pkgs) system; };
  src = builtins.fetchTree {
    type = "github";
    owner = "cursortab";
    repo = "cursortab.nvim";
    rev = "1724c382682415e80e9188b2b1cd2cc4d3f66f57";
    narHash = "sha256-mXn3PfMA5Z8iSlUJzeypm9Ps5aCtb7GbXAmuWohi26I=";
  };
  server = tools.buildGoModule {
    pname = "cursortab";
    version = "1724c38";
    src = "${src}/server";
    vendorHash = "sha256-4S14Vm2Ju084uxB2Zlku4z5AmIZkNZkQpiNgYrcqIbg=";
    subPackages = [ "." ];
  };
  plugin = tools.runCommand "cursortab.nvim" {} ''
    mkdir -p $out/server
    cp -r ${src}/lua ${src}/doc $out/
    ln -s ${server}/bin/cursortab $out/server/cursortab
  '';
  # Match the Darwin overlay for the known Qwen quantization snapshot mismatch.
  llama = tools.llama-cpp.overrideAttrs (old: {
    disabledTests = (old.disabledTests or []) ++ [ "test-quant-type-selection" ];
  });
  sweep = tools.fetchurl {
    url = "https://huggingface.co/sweepai/sweep-next-edit-1.5b/resolve/409016591c6c1a94f545f22328a85a3516118f34/sweep-next-edit-1.5b.q8_0.v2.gguf";
    hash = "sha256-EyHqXl11KeYPl3DGoLOpZfiVQtFs9K5RurJn9qiBUNo=";
  };
in {
  package = tools.neovim-unwrapped;
  # Neovim 0.12 can return nil without throwing for Oil and other
  # filetypes without a parser. Keep highlighting for supported languages.
  plugins.rainbow-delimiters.package = pkgs.vimPlugins.rainbow-delimiters-nvim.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace lua/rainbow-delimiters/lib.lua \
        --replace-fail 'if not success then return end' 'if not success or not parser then return end'
    '';
  });
  extraPlugins = [ plugin ];
  plugins.cmp.settings.experimental.ghost_text = lib.mkForce false;
  extraConfigLuaPre = lib.mkBefore ''
    vim.g.local_trial = true
    vim.env.NVIM_CODEX_AUTO = "0"
  '';
  extraConfigLuaPost = lib.mkAfter ''
    require("local_trial").setup("${llama}/bin/llama-server", "${sweep}")
  '';
  extraFiles."lua/local_trial.lua".source = ./local_trial.lua;
}
