{
  plugins.conform-nvim = {
    enable = true;
    settings = {
      notify_on_error = true;
      formatters_by_ft = {
        nix = [ "nixfmt" ];
        c = [ "clang-format" ];
        cpp = [ "clang-format" ];
        python = [ "ruff_organize_imports" "ruff_format" ];
        swift = {
          __unkeyed-1 = "swift_format";
          lsp_format = "fallback";
        };
      };
    };
  };

  keymaps = [
    {
      mode = [ "n" "x" ];
      key = "<leader>mp";
      action = "<cmd>lua require('conform').format({ timeout_ms = 3000 })<cr>";
      options = {
        silent = true;
        desc = "Format buffer or selection";
      };
    }
    {
      mode = "n";
      key = "<leader>ci";
      action.__raw = ''
        function()
          local filter = { bufnr = 0 }
          vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
        end
      '';
      options.desc = "Toggle inlay hints for this buffer";
    }
  ];

  plugins.lsp = {
    enable = true;
    servers = {
      lua_ls.enable = true;
      nil_ls.enable = true;
      clangd = {
        enable = true;
        extraOptions.cmd = [ "clangd" "--background-index" "--clang-tidy" "--completion-style=detailed" ];
      };

      basedpyright = {
        enable = true;
        settings.basedpyright = {
          disableOrganizeImports = true;
          analysis = {
            autoImportCompletions = true;
            typeCheckingMode = "standard";
            diagnosticSeverityOverrides.reportUnusedImport = "none";
            diagnosticMode = "openFilesOnly";
          };
        };
        extraOptions.before_init.__raw = ''
          function(_, config)
            local root = config.root_dir
            local env = root and (root .. "/.venv") or nil
            if not env or vim.fn.executable(env .. "/bin/python") == 0 then
              env = vim.env.VIRTUAL_ENV
            end
            if env and vim.fn.executable(env .. "/bin/python") == 1 then
              config.settings.python = { pythonPath = env .. "/bin/python" }
            end
          end
        '';
      };
      ruff = {
        enable = true;
        # Keep type information and hovers with BasedPyright.
        onAttach.function = "client.server_capabilities.hoverProvider = false";
      };

      sourcekit = {
        enable = true;
        # Use the project's Swift toolchain, including Xcode's active SDK.
        package = null;
        filetypes = [ "swift" "objc" "objcpp" ];
        extraOptions = {
          single_file_support = true;
          cmd.__raw = ''
            (function()
              if vim.fn.executable("sourcekit-lsp") == 1 then return { "sourcekit-lsp" } end
              if vim.fn.executable("xcrun") == 1 then return { "xcrun", "sourcekit-lsp" } end
              -- Some Linux images symlink only swift and swiftc onto PATH.
              local swift = vim.fn.exepath("swift")
              if swift ~= "" then
                local server = vim.fn.fnamemodify(vim.fn.resolve(swift), ":h") .. "/sourcekit-lsp"
                if vim.fn.executable(server) == 1 then return { server } end
              end
              return { "sourcekit-lsp" }
            end)()
          '';
        };
      };
    };

    keymaps = {
      silent = true;
      lspBuf = {
        gd = {
          action = "definition";
          desc = "Goto Definition";
        };
        gr = {
          action = "references";
          desc = "Goto References";
        };
        gD = {
          action = "declaration";
          desc = "Goto Declaration";
        };
        gI = {
          action = "implementation";
          desc = "Goto Implementation";
        };
        gT = {
          action = "type_definition";
          desc = "Type Definition";
        };
        K = {
          action = "hover";
          desc = "Hover";
        };
        "<leader>cw" = {
          action = "workspace_symbol";
          desc = "Workspace Symbol";
        };
        "<leader>cr" = {
          action = "rename";
          desc = "Rename";
        };
        "<leader>ca" = {
          action = "code_action";
          desc = "Code Action";
        };
        "<C-k>" = {
          action = "signature_help";
          desc = "Signature Help";
        };
      };
      diagnostic = {
        "<leader>cd" = {
          action = "open_float";
          desc = "Line Diagnostics";
        };
        "[d" = {
          action = "goto_prev";
          desc = "Previous Diagnostic";
        };
        "]d" = {
          action = "goto_next";
          desc = "Next Diagnostic";
        };
      };
    };
  };

  plugins = {
    treesitter = {
      enable = true;
      nixGrammars = true;
      settings = {
        highlight.enable = true;
        indent.enable = true;
        autopairs.enable = true;
        # Grammars are provided by nix via `nixGrammars = true` above.
        # Do NOT set `ensure_installed` here — it forces nvim-treesitter to
        # re-install parsers into ~/.local/share/nvim/site/parser/, which
        # fails on machines where that dir doesn't exist.
      };
    };
    treesitter-context = {
      enable = true;
      settings = { max_lines = 2; };
    };
    rainbow-delimiters.enable = true;
  };
}
