# LedgerMem for Neovim

Persistent memory for AI coding workflows. A small, dependency-free Neovim plugin that talks to the LedgerMem API.

## Requirements

- Neovim 0.9+
- `curl` on `$PATH`
- (optional) [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) for a richer picker

## Install

### lazy.nvim

```lua
{
  "ledgermem/ledgermem-neovim",
  cmd = { "LedgerMemSearch", "LedgerMemAdd", "LedgerMemRecent", "LedgerMemDelete" },
  config = function()
    require("ledgermem").setup({
      api_key = vim.env.LEDGERMEM_API_KEY,
      workspace_id = vim.env.LEDGERMEM_WORKSPACE_ID,
      -- optional:
      -- endpoint = "https://api.ledgermem.dev",
      -- default_limit = 10,
      -- use_telescope = true,
    })
  end,
}
```

### packer.nvim

```lua
use {
  "ledgermem/ledgermem-neovim",
  config = function()
    require("ledgermem").setup({
      api_key = vim.env.LEDGERMEM_API_KEY,
      workspace_id = vim.env.LEDGERMEM_WORKSPACE_ID,
    })
  end,
}
```

## Commands

| Command | Description |
| --- | --- |
| `:LedgerMemSearch [query]` | Search memories. Prompts when no arg is given. |
| `:LedgerMemAdd [text]` | Save argument or current visual selection. |
| `:LedgerMemRecent` | Show the most recent N memories. |
| `:LedgerMemDelete [id]` | Delete a memory. Prompts when no arg is given. |

Suggested keymaps:

```lua
vim.keymap.set("n", "<leader>ms", "<cmd>LedgerMemSearch<cr>", { desc = "LedgerMem search" })
vim.keymap.set("v", "<leader>ma", "<cmd>LedgerMemAdd<cr>",    { desc = "LedgerMem add selection" })
vim.keymap.set("n", "<leader>mr", "<cmd>LedgerMemRecent<cr>", { desc = "LedgerMem recent" })
```

## Tests

The test suite uses [plenary.nvim](https://github.com/nvim-lua/plenary.nvim)'s busted runner with a stubbed `vim.system()`.

```bash
nvim --headless -u NONE \
  -c "lua require('plenary.busted')" \
  -c "PlenaryBustedDirectory tests/ {minimal_init = 'tests/spec_helper.lua'}"
```

## License

MIT — see [LICENSE](./LICENSE).
