{ pkgs, lib, ... }:
let
  # The locked Darwin packages lack cached Node 22 builds. Extract the official
  # signed binary unchanged, including its license. Release SHA-256 checksums:
  # https://nodejs.org/dist/v22.24.0/SHASUMS256.txt
  darwinNode =
    let
      arm = pkgs.stdenv.hostPlatform.isAarch64;
      version = "22.24.0";
      dir = "node-v${version}-darwin-${if arm then "arm64" else "x64"}";
      archive = pkgs.fetchurl {
        url = "https://nodejs.org/dist/v${version}/${dir}.tar.gz";
        sha256 = if arm
          then "3c50870c74752340f1413be9b5005f1b1d71dbbe8e1a890a9425568614a75b5b"
          else "c31d8e8e0312aa534472f9bbc08745cc00df11ec32038a29a52c34a486478741";
      };
    in
    pkgs.runCommand "copilot-node-${version}" { } ''
      mkdir -p "$out"
      tar -xzf ${archive} -C "$out" --strip-components=1 ${dir}/bin/node ${dir}/LICENSE
      "$out/bin/node" --experimental-sqlite -e 'require("node:sqlite")'
    '';
  node = if pkgs.stdenv.hostPlatform.isDarwin then darwinNode else pkgs.nodejs_22;
in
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
    copilot_node_command = [ "${node}/bin/node" "--experimental-sqlite" ];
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
