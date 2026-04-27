--- LedgerMem Neovim plugin entry point.
local M = {}

--- Plugin configuration. Use setup() to override.
M.config = {
  api_key = nil,
  workspace_id = nil,
  endpoint = "https://api.ledgermem.dev",
  default_limit = 10,
  use_telescope = nil, -- auto-detect when nil
  timeout_ms = 15000,
}

--- Configure LedgerMem.
---@param opts table|nil
function M.setup(opts)
  opts = opts or {}
  for k, v in pairs(opts) do
    if v ~= nil then
      M.config[k] = v
    end
  end
  -- Pull from env when settings are missing.
  M.config.api_key = M.config.api_key or vim.env.LEDGERMEM_API_KEY
  M.config.workspace_id = M.config.workspace_id or vim.env.LEDGERMEM_WORKSPACE_ID

  if M.config.use_telescope == nil then
    M.config.use_telescope = pcall(require, "telescope")
  end

  require("ledgermem.commands").register()
end

--- Internal accessor used by submodules. Throws when unconfigured.
---@return table
function M.get_config()
  if not M.config.api_key or M.config.api_key == "" then
    error("LedgerMem: api_key is not set. Call require('ledgermem').setup({...}) or set $LEDGERMEM_API_KEY.")
  end
  if not M.config.workspace_id or M.config.workspace_id == "" then
    error("LedgerMem: workspace_id is not set. Call setup({...}) or set $LEDGERMEM_WORKSPACE_ID.")
  end
  return M.config
end

return M
