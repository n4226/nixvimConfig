{ self, pkgs, ... }: {
  # Import all your configuration modules here
  imports = [
    ./bufferline.nix
    ./workbench.nix
    ./telescope.nix
    ./git.nix
    ./lsp.nix
    ./completion.nix
    ./agent.nix
    ./split_cmds.nix
    ./spellcheck.nix
    ./obsidian.nix
    ./harpoon.nix
    ./undotree.nix
    ./convienience_keymaps.nix
  ];

  config = {
    #colorschemes.gruvbox.enable = true;
    colorschemes.tokyonight.enable = true;
    colorschemes.tokyonight.settings.transparent = true;

    plugins = {
      lualine.enable = true;
      web-devicons.enable = true;

      render-markdown = {
        enable = true;
        # Keep toggles reliable across hidden notes and bound table padding
        # to the pane width. Recheck these fixes when updating nixpkgs.
        package = pkgs.vimPlugins.render-markdown-nvim.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./render-markdown.patch ];
        });
        settings = {
          # Keep the cursor line rendered, including while typing or selecting.
          render_modes = true;
          anti_conceal.enabled = false;
          sign.enabled = false;
          win_options = {
            concealcursor.rendered = "nvic";
            linebreak = {
              default.__raw = "vim.o.linebreak";
              rendered = true;
            };
          };
        };
      };

      oil = {
        enable = true;
        settings = {
          view_options = { show_hidden = true; };
          keymaps = { "<leader>qq" = "actions.close"; };
        };
      };

      nvim-autopairs = { enable = true; };
      trouble.enable = true;

    };

    globals.mapleader = " ";
    enableMan = true;

    extraPlugins = with pkgs.vimPlugins; [
      modicator-nvim
      vim-be-good
      (pkgs.vimUtils.buildVimPlugin {
        pname = "ouroboros.nvim";
        version = "f528c0baf0b872b37036c166a144abcfc4752ec9";
        src = pkgs.fetchFromGitHub {
          owner = "jakemason";
          repo = "ouroboros.nvim";
          rev = "f528c0baf0b872b37036c166a144abcfc4752ec9";
          sha256 = "sha256-PEyXMsCkK9yR39iU5h6rSjXJFUTCB8R4hzWQX25H3h0";
        };
      })
      zoomwintab-vim
    ];

    # Let Modicator pick up Lualine's mode colors after theme setup.
    extraConfigLuaPost = ''
      require("modicator").setup()
    '';

    opts = {
      number = true;
      relativenumber = true;
      termguicolors = true;
      cursorline = true;
      cursorlineopt = "number";

      #indenting
      tabstop = 2;
      softtabstop = 2;
      shiftwidth = 2;
      expandtab = true;

      updatetime = 100;
      undofile = true;
      hlsearch = false;
      incsearch = true;

      scrolloff = 8;

      conceallevel = 2;
    };
    vimAlias = true;

    extraFiles."after/ftplugin/markdown.lua".source = ./markdown.lua;

    # configure swift file tabs
    files = {
      "after/ftplugin/swift.lua" = {
        localOpts = {
          #indenting
          tabstop = 2;
          softtabstop = 2;
          shiftwidth = 2;
          expandtab = true;
        };
      };
    };

    keymaps = [
      {
        key = "-";
        action = "<Cmd>Oil<CR>";
        options.desc = "Open parent directory in current window";
      }

      # exit terminal mode with esc
      {
        mode = "t";
        key = "<esc>";
        action = "<C-\\><C-n>";
        options.desc = "Exit Terminal Mode";
      }

      # movement
      {
        mode = "n";
        key = "<D-j>";
        action = "<C-d>zz";
        options.desc = "Scroll down and center";
      }
      {
        mode = "n";
        key = "<D-k>";
        action = "<C-u>zz";
        options.desc = "Scroll up and center";
      }
      {
        mode = "v";
        key = "<D-j>";
        action = "<C-d>zz";
        options.desc = "Scroll down and center";
      }
      {
        mode = "v";
        key = "<D-k>";
        action = "<C-u>zz";
        options.desc = "Scroll up and center";
      }
      # also bind for Alt key so TMUX can remap D-j to A-j which will be seen here
      {
        mode = "n";
        key = "<A-j>";
        action = "<C-d>zz";
        options.desc = "Scroll down and center";
      }
      {
        mode = "n";
        key = "<A-k>";
        action = "<C-u>zz";
        options.desc = "Scroll up and center";
      }
      {
        mode = "v";
        key = "<A-j>";
        action = "<C-d>zz";
        options.desc = "Scroll down and center";
      }
      {
        mode = "v";
        key = "<A-k>";
        action = "<C-u>zz";
        options.desc = "Scroll up and center";
      }
      # also bind esc + j and k for iterm remaping of cmd
      {
        mode = "n";
        key = "<Esc>[j";
        action = "<C-d>zz";
        options.desc = "Scroll down and center";
      }
      {
        mode = "n";
        key = "<Esc>[k";
        action = "<C-u>zz";
        options.desc = "Scroll up and center";
      }
      {
        mode = "v";
        key = "<Esc>[j";
        action = "<C-d>zz";
        options.desc = "Scroll down and center";
      }
      {
        mode = "v";
        key = "<Esc>[k";
        action = "<C-u>zz";
        options.desc = "Scroll up and center";
      }

      # other cmds
      # go back file
      {
        mode = "n";
        key = "_";
        action = "<CMD>b#<CR>";
        options.desc = "Alternate buffer";
      }
      {
        mode = "n";
        key = "<Esc>[_";
        action = "<CMD>b#<CR>";
        options.desc = "Alternate buffer";
      }
      # go back (includes oil pages)
      {
        mode = "n";
        key = "gb";
        action = "<C-o>";
        options.desc = "Jump back";
      }
      # header cpp toggle
      {
        mode = "n"; # normal mode
        key = "<A-o>"; # Alt+o
        action = "<cmd>Ouroboros<CR>";
        options.desc = "Switch header and implementation";
      }
      {
        mode = "n"; # normal mode
        key = "<Esc>[o"; # Alt+o
        action = "<cmd>Ouroboros<CR>";
        options.desc = "Switch header and implementation";
      }

      {
        mode = "n";
        key = "n";
        action = "nzz";
        options.desc = "Next match and center";
      }
      {
        mode = "n";
        key = "N";
        action = "Nzz";
        options.desc = "Previous match and center";
      }

      # Tabs
      { mode = "n"; key = "<leader>tn"; action = "<Cmd>tabnew<CR>"; options.desc = "Create tab"; }
      { mode = "n"; key = "<leader>td"; action = "<Cmd>tabclose<CR>"; options.desc = "Close tab"; }
      { mode = "n"; key = "<leader>ts"; action = "<Cmd>tabnext<CR>"; options.desc = "Next tab"; }
      { mode = "n"; key = "<leader>tp"; action = "<Cmd>tabprevious<CR>"; options.desc = "Previous tab"; }
    ];
  };
}
