-- Space is the leader key: press it and wait to see what's available.
vim.g.mapleader = " "

local o = vim.o
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.termguicolors = true
o.wrap = false
o.scrolloff = 6
o.splitright = true
o.splitbelow = true
o.ignorecase = true
o.smartcase = true
o.undofile = true
o.confirm = true
o.updatetime = 250
o.winborder = "rounded"
-- Used when a project has no .editorconfig
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
-- Yank and paste use the system clipboard
o.clipboard = "unnamedplus"

vim.api.nvim_create_autocmd("TextYankPost", {
    callback = function() vim.hl.on_yank() end,
})

local map = vim.keymap.set
map("n", "<Esc>", "<cmd>nohlsearch<cr>")
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window below" })
map("n", "<C-k>", "<C-w>k", { desc = "Window above" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })
map({ "i", "c" }, "<C-BS>", "<C-w>", { desc = "Delete word before" })
map({ "i", "c" }, "<C-h>", "<C-w>", { desc = "Delete word before" }) -- what some terminals send for it
map("i", "<C-Del>", "<C-o>dw", { desc = "Delete word after" })

-- Versions are pinned in nvim-pack-lock.json; :packupdate moves them.
local gh = "https://github.com/"
vim.pack.add({
    gh .. "neovim/nvim-lspconfig",
    gh .. "mason-org/mason.nvim",
    gh .. "nvim-treesitter/nvim-treesitter",
    { src = gh .. "saghen/blink.cmp", version = vim.version.range("1") },
    gh .. "ibhagwan/fzf-lua",
    gh .. "lewis6991/gitsigns.nvim",
    gh .. "stevearc/conform.nvim",
    gh .. "stevearc/oil.nvim",
    gh .. "folke/which-key.nvim",
    gh .. "m4xshen/hardtime.nvim",
    gh .. "Mofiqul/vscode.nvim",
})

-- VS Code's dark colours on the terminal's own background
require("vscode").setup({ transparent = true })
vim.cmd.colorscheme("vscode")

require("tools")
require("lsp")
require("editor")
require("habits")
