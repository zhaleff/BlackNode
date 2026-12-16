vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.o.termguicolors = true

vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.wrap = false
vim.opt.cursorline = true
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.updatetime = 150
vim.opt.timeoutlen = 400
vim.opt.undofile = true
vim.opt.swapfile = false
vim.opt.signcolumn = "auto"
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8
vim.opt.showmode = false
vim.opt.breakindent = true
vim.opt.linebreak = true
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
vim.opt.pumblend = 10
vim.opt.winblend = 10
vim.opt.splitkeep = "screen"
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.hlsearch = false
vim.opt.confirm = true
vim.opt.inccommand = "split"

vim.opt.fillchars = {
  horiz = "─",
  horizup = "┴",
  horizdown = "┬",
  vert = "│",
  vertleft = "┤",
  vertright = "├",
  verthoriz = "┼",
}

vim.opt.virtualedit = "insert"

vim.opt.diffopt = {
  "vertical",
  "hiddenoff",
  "filler",
}

vim.opt.formatoptions:remove({ "c", "o", "r" })

vim.opt.jumpoptions = "view"
vim.opt.wildmode = "longest:full,full"
vim.opt.mousescroll = "ver:1,hor:6"
vim.opt.shortmess:append("c")
vim.opt.winborder = "rounded"
