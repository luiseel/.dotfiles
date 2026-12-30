-- Colors of rex's built-in "Velvet Dusk" theme, mapped to Rose Pine's names.
-- Values marked "derived" are shades between the theme's own colors.
local velvet_dusk = {
  _nc = '#130e1c', -- derived
  base = '#171122',
  surface = '#1d162b', -- derived
  overlay = '#241a35',
  muted = '#635677',
  subtle = '#9487ad', -- derived
  text = '#d6cbe6',
  love = '#e07396',
  gold = '#dcae76',
  rose = '#ef92ae',
  pine = '#7f95dc',
  foam = '#7fb8c4',
  iris = '#b98ae0',
  leaf = '#83bb8d',
  highlight_low = '#1f172e', -- derived
  highlight_med = '#372a52',
  highlight_high = '#4a3a6b' -- derived
}

return {
  'rose-pine/neovim',
  name = 'rose-pine',
  lazy = false,
  priority = 1000,
  config = function()
    -- Other terminals (Ghostty) use Rose Pine Moon.
    if vim.env.TERM_PROGRAM == 'rex' then
      require('rose-pine').setup({palette = {moon = velvet_dusk}})
    end
    vim.cmd('colorscheme rose-pine-moon')
  end
}
