{ pkgs, ... }:
{
  # LuaSnip registers expansions with repeat#set for dot-repeat.
  extraPlugins = [ pkgs.vimPlugins.vim-repeat ];

  plugins.luasnip = {
    enable = true;
    settings = {
      enable_autosnippets = true;
      delete_check_events = "TextChanged,InsertLeave";
    };
    fromVscode = [ { paths = "${pkgs.vimPlugins.friendly-snippets}"; } ];
    fromSnipmate = [ { paths = "${./snippets}"; } ];
  };

  plugins.cmp = {
    enable = true;
    # Also advertises snippet support to the language servers.
    autoEnableSources = true;
    settings = {
      preselect = "cmp.PreselectMode.None";
      completion.completeopt = "menu,menuone,noinsert,noselect";
      experimental.ghost_text = true;
      snippet.expand = ''
        function(args) require("luasnip").lsp_expand(args.body) end
      '';
      sources = [
        { name = "nvim_lsp"; group_index = 1; }
        { name = "path"; group_index = 1; }
        { name = "luasnip"; group_index = 1; keyword_length = 2; }
        { name = "buffer"; group_index = 2; keyword_length = 4; }
      ];

      mapping = {
        "<C-x><C-a>" = ''cmp.mapping(function() require("inline_agent").request("inline") end)'';
        "<Tab>" = ''
          cmp.mapping(function(fallback)
            local snip = require("luasnip")
            if require("inline_agent").accept() then return end
            if vim.g.local_trial and require("cursortab").accept() then return end
            if cmp.get_selected_entry() then
              cmp.confirm()
            elseif snip.expand_or_locally_jumpable() then
              cmp.abort()
              snip.expand_or_jump()
            elseif vim.g.loaded_copilot and vim.fn["copilot#GetDisplayedSuggestion"]().text ~= "" then
              cmp.abort()
              vim.api.nvim_feedkeys(vim.fn["copilot#Accept"](""), "in", false)
            elseif cmp.visible() then
              cmp.confirm({ select = true })
            else
              fallback()
            end
          end, { "i", "s" })
        '';
        "<S-Tab>" = ''
          cmp.mapping(function(fallback)
            local snip = require("luasnip")
            if vim.g.local_trial and require("cursortab").partial_accept() then return end
            if snip.locally_jumpable(-1) then
              cmp.abort()
              snip.jump(-1)
            elseif cmp.visible() then
              cmp.select_prev_item()
            else
              fallback()
            end
          end, { "i", "s" })
        '';
        "<C-n>" = "cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Select })";
        "<C-p>" = "cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Select })";
        "<C-y>" = "cmp.mapping.confirm({ select = true })";
        "<CR>" = "cmp.mapping.confirm({ select = false })";
        "<S-CR>" = "cmp.mapping.confirm({ behavior = cmp.ConfirmBehavior.Replace, select = false })";
        "<C-e>" = ''
          cmp.mapping(function()
            cmp.abort()
            require("inline_agent").cancel()
            if vim.g.local_trial then require("local_trial").dismiss() end
            if vim.g.loaded_copilot then vim.fn["copilot#Dismiss"]() end
          end, { "i" })
        '';
        "<C-f>" = "cmp.mapping.scroll_docs(4)";
        "<C-d>" = "cmp.mapping.scroll_docs(-4)";
        "<C-Space>" = "cmp.mapping.complete()";
        "<C-x><C-o>" = "cmp.mapping.complete()";
      };

      formatting = {
        fields = [ "kind" "abbr" "menu" ];
        expandable_indicator = true;
        format = ''
          function(entry, item)
            local labels = { nvim_lsp = "LSP", path = "Path", luasnip = "Snippet", buffer = "Buffer" }
            item.menu = "[" .. (labels[entry.source.name] or entry.source.name) .. "]"
            return item
          end
        '';
      };
      performance = {
        debounce = 40;
        fetching_timeout = 200;
        max_view_entries = 10;
      };
      window = {
        completion.border = "rounded";
        documentation.border = "rounded";
      };
    };
  };

  plugins.lsp-signature = {
    enable = true;
    settings = {
      hint_enable = false;
      doc_lines = 2;
      # Below 50 the pinned plugin defers to a visible completion menu.
      zindex = 40;
      handler_opts.border = "rounded";
    };
  };

  extraConfigLuaPost = ''
    -- A call signature may already be open before the first completion arrives.
    require("cmp").event:on("menu_opened", function()
      require("lsp_signature.helper").close_float_win(true)
    end)
    require("cmp").event:on("confirm_done", require("nvim-autopairs.completion.cmp").on_confirm_done())
  '';
}
