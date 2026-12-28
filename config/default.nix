{ lib, pkgs, ... }: {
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
    extraFiles."lua/scrollback_colors.lua".source = ./scrollback_colors.lua;

    # Share movement and Tokyo Night setup before starting any editor plugins.
    extraConfigLuaPre = lib.mkAfter ''
      vim.o.number = true
      vim.o.relativenumber = true
      -- Keep folds and signs on the left. Right-align numbers on real lines
      -- only, leaving unnumbered windows and wrapped continuations clear.
      vim.o.statuscolumn = [[%C%s%=%{v:virtnum || (!&nu && !&rnu) ? "" : (&rnu && (v:relnum || !&nu) ? v:relnum : v:lnum) . " "}]]

      -- Keep the change local to the editing window. ModeChanged also catches Ctrl-C.
      vim.api.nvim_create_autocmd("ModeChanged", {
        pattern = { "*:[iR]*", "[iR]*:*" },
        callback = function()
          if vim.v.event.new_mode:match("^[iR]") then
            if vim.wo.number and vim.wo.relativenumber then
              vim.w.restore_relativenumber = true
              vim.wo.relativenumber = false
            end
          elseif vim.w.restore_relativenumber then
            vim.w.restore_relativenumber = nil
            vim.wo.relativenumber = vim.wo.number
          end
        end,
      })

      for _, key in ipairs({ "<D-j>", "<A-j>", "<Esc>[j" }) do
        vim.keymap.set({ "n", "v" }, key, "<C-d>zz", { desc = "Scroll down and center" })
      end
      for _, key in ipairs({ "<D-k>", "<A-k>", "<Esc>[k" }) do
        vim.keymap.set({ "n", "v" }, key, "<C-u>zz", { desc = "Scroll up and center" })
      end
      vim.keymap.set("n", "gb", "<C-o>", { desc = "Jump back" })
      vim.keymap.set("n", "n", "nzz", { desc = "Next match and center" })
      vim.keymap.set("n", "N", "Nzz", { desc = "Previous match and center" })

      if vim.env.NVIM_SCROLLBACK == "1" then
        vim.cmd.colorscheme("tokyonight")
        return dofile("${./scrollback.lua}")
      end
    '';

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

      # Tabs
      { mode = "n"; key = "<leader>tn"; action = "<Cmd>tabnew<CR>"; options.desc = "Create tab"; }
      { mode = "n"; key = "<leader>td"; action = "<Cmd>tabclose<CR>"; options.desc = "Close tab"; }
      { mode = "n"; key = "<leader>ts"; action = "<Cmd>tabnext<CR>"; options.desc = "Next tab"; }
      { mode = "n"; key = "<leader>tp"; action = "<Cmd>tabprevious<CR>"; options.desc = "Previous tab"; }
    ];
  };
}
