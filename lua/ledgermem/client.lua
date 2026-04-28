--- HTTP client for the LedgerMem REST API.
--- Uses vim.system() with curl — no external Lua HTTP dependencies required.
local M = {}

local function require_config()
  return require("ledgermem").get_config()
end

--- Build curl arguments. The API key is NOT embedded in argv: it is sent via
--- a temp file referenced by `-K` / `--config` so it never appears in `ps`
--- output or /proc/<pid>/cmdline.
local function build_curl_args(method, url, headers, body, timeout_ms, config_file, body_file)
  local args = {
    "curl",
    "-sS",
    "--fail-with-body",
    "-X", method,
    "--max-time", tostring(math.floor((timeout_ms or 15000) / 1000)),
  }
  if config_file then
    table.insert(args, "-K")
    table.insert(args, config_file)
  else
    -- Fallback for tests or callers that pass headers explicitly.
    for _, h in ipairs(headers or {}) do
      table.insert(args, "-H")
      table.insert(args, h)
    end
  end
  if body_file then
    table.insert(args, "--data-binary")
    table.insert(args, "@" .. body_file)
  elseif body ~= nil then
    table.insert(args, "--data-binary")
    table.insert(args, body)
  end
  table.insert(args, url)
  return args
end

--- Run a request synchronously and return the parsed JSON.
---@param method string
---@param path string
---@param body table|nil
---@return any
local function write_secure_temp(contents)
  local path = vim.fn.tempname()
  local f = assert(io.open(path, "wb"))
  f:write(contents)
  f:close()
  -- Best-effort 0600 perms so other local users can't read the API key.
  pcall(vim.loop.fs_chmod, path, tonumber("600", 8))
  return path
end

local function request(method, path, body)
  local cfg = require_config()
  local url = cfg.endpoint:gsub("/$", "") .. path
  -- Build a curl config file that holds the Authorization header, then point
  -- curl at it via `-K`. The API key never appears in argv.
  local config_lines = {
    string.format('header = "Authorization: Bearer %s"', cfg.api_key:gsub('"', '\\"')),
    'header = "Accept: application/json"',
  }
  local payload = nil
  if body ~= nil then
    payload = vim.json.encode(body)
    table.insert(config_lines, 'header = "Content-Type: application/json"')
  end
  local config_file = write_secure_temp(table.concat(config_lines, "\n") .. "\n")
  local args = build_curl_args(method, url, nil, payload, cfg.timeout_ms, config_file, nil)
  local result = vim.system(args, { text = true }):wait()
  -- Clean up the temp config file even on error.
  pcall(os.remove, config_file)
  if result.code ~= 0 then
    local stderr = result.stderr or ""
    local stdout = result.stdout or ""
    error(string.format("LedgerMem %s %s failed (exit %d): %s", method, path, result.code, stderr ~= "" and stderr or stdout))
  end
  if not result.stdout or result.stdout == "" then
    return nil
  end
  local ok, decoded = pcall(vim.json.decode, result.stdout)
  if not ok then
    error("LedgerMem: failed to parse JSON response: " .. decoded)
  end
  return decoded
end

--- Search the workspace.
---@param query string
---@param limit integer|nil
---@return table[]
function M.search(query, limit)
  local cfg = require_config()
  return request("POST", "/v1/search", {
    query = query,
    workspaceId = cfg.workspace_id,
    limit = limit or cfg.default_limit,
  }) or {}
end

--- Add a memory.
---@param content string
---@param metadata table|nil
---@return table
function M.add(content, metadata)
  local cfg = require_config()
  return request("POST", "/v1/memories", {
    content = content,
    workspaceId = cfg.workspace_id,
    metadata = metadata or {},
  })
end

--- Recent memories.
---@param limit integer|nil
---@return table[]
function M.recent(limit)
  local cfg = require_config()
  local url = string.format(
    "/v1/memories?workspaceId=%s&limit=%d&order=desc",
    vim.uri_encode(cfg.workspace_id),
    limit or cfg.default_limit
  )
  return request("GET", url) or {}
end

--- Delete a memory by ID.
---@param id string
function M.delete(id)
  local cfg = require_config()
  request(
    "DELETE",
    string.format("/v1/memories/%s?workspaceId=%s", vim.uri_encode(id), vim.uri_encode(cfg.workspace_id))
  )
end

-- Internal helper exposed for tests.
M._build_curl_args = build_curl_args

return M
