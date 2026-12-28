-- The input is terminal output. Never treat it as a file or persist it.
vim.o.loadplugins = false
vim.g.did_load_filetypes = 1
vim.o.modeline = false
vim.o.shadafile = "NONE"
vim.o.swapfile = false
vim.o.undofile = false
vim.o.undolevels = -1
vim.o.write = false
vim.o.showmode = false
vim.o.laststatus = 2
vim.o.cmdheight = 0
vim.o.statusline = " SCROLLBACK %= %l/%L "
vim.api.nvim_set_hl(0, "Normal", {})
vim.api.nvim_set_hl(0, "StatusLine", { bold = true })
vim.opt.fillchars:append({ eob = " " })
vim.o.clipboard = "unnamedplus"

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    require("scrollback_colors")()
    vim.bo.buftype = "nofile"
    vim.bo.bufhidden = "wipe"
    vim.bo.modified = false
    vim.bo.readonly = true
    vim.bo.modifiable = false
    -- Ignore empty rows below the prompt on a partially filled screen.
    vim.cmd.normal({ "G", bang = true })
    if not vim.api.nvim_get_current_line():find("%S") then
      vim.fn.search([[\S]], "bW")
      vim.cmd.normal({ "0", bang = true })
    end
  end,
})

vim.keymap.set({ "n", "x" }, "q", "<Cmd>qa!<CR>", { desc = "Close scrollback" })
vim.keymap.set("n", "Y", '"+yy<Cmd>qa!<CR>', { silent = true, desc = "Copy line and close scrollback" })
vim.keymap.set("x", "Y", '"+y<Cmd>qa!<CR>', { silent = true, desc = "Copy and close scrollback" })
