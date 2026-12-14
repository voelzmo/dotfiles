-- Modus Operandi Tinted: a warm off-white background instead of pure white, accents still meet WCAG AAA (>= 7:1).
-- Matches the "modus_operandi_tinted" color preset in iTerm, imported from iterm/modus_operandi_tinted.itermcolors.
return {
  {
    "miikanissi/modus-themes.nvim",
    priority = 1000,
    -- the theme doesn't set 'background' and terminal detection isn't guaranteed; plugins read it to pick colors
    init = function()
      vim.o.background = "light"
    end,
    opts = { style = "modus_operandi", variants = { modus_operandi = "tinted" } },
  },
  { "LazyVim/LazyVim", opts = { colorscheme = "modus_operandi" } },
}
