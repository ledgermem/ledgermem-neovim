" LedgerMem auto-load shim — registers user commands without forcing a require.
" The actual setup() call happens in the user's plugin manager config.

if exists('g:loaded_ledgermem')
  finish
endif
let g:loaded_ledgermem = 1

if !has('nvim-0.9')
  echohl WarningMsg
  echom 'LedgerMem requires Neovim 0.9+'
  echohl None
  finish
endif

lua require('ledgermem.commands').register()
