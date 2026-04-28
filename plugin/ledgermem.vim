" LedgerMem auto-load shim — registers user commands without forcing a require.
" The actual setup() call happens in the user's plugin manager config.

if exists('g:loaded_ledgermem')
  finish
endif
let g:loaded_ledgermem = 1

" client.lua uses vim.system() which only exists from Neovim 0.10. The previous
" 0.9 gate let users on 0.9 load the plugin and then crash with
" "attempt to call field 'system' (a nil value)" the first time they ran a
" command — fail loudly at load time instead.
if !has('nvim-0.10')
  echohl WarningMsg
  echom 'LedgerMem requires Neovim 0.10+ (uses vim.system)'
  echohl None
  finish
endif

lua require('ledgermem.commands').register()
