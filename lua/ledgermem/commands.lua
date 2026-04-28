--- User commands for LedgerMem.
local M = {}

local registered = false

local function safe_call(fn, on_value)
  local ok, result = pcall(fn)
  if not ok then
    vim.notify(tostring(result), vim.log.levels.ERROR, { title = "LedgerMem" })
    return
  end
  if on_value then
    on_value(result)
  end
end

local function preview(text, max)
  text = (text or ""):gsub("\n.*", "")
  if #text > (max or 80) then
    return text:sub(1, (max or 80) - 3) .. "..."
  end
  return text
end

local function open_in_scratch(memory)
  -- Normalize line endings before splitting. Memories ingested from Windows
  -- editors or copy/paste may contain CRLF; vim.api.nvim_buf_set_lines rejects
  -- any embedded "\n" or "\r" in a line and raises E5108, so strip CR first
  -- and let vim.split do the actual line break.
  local normalized = (memory.content or ""):gsub("\r\n?", "\n")
  local lines = vim.split(normalized, "\n", { plain = true })
  vim.cmd("vnew")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "markdown"
  -- Buffer names must be unique. Two memories with the same id (or a missing
  -- id) would collide and nvim_buf_set_name would error; suffix with a
  -- per-buffer counter to keep them distinct.
  local name = "ledgermem://" .. (memory.id or "memory") .. "#" .. tostring(buf)
  vim.api.nvim_buf_set_name(buf, name)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

local function show_results(results)
  if #results == 0 then
    vim.notify("No matches.", vim.log.levels.INFO, { title = "LedgerMem" })
    return
  end
  local cfg = require("ledgermem").config
  if cfg.use_telescope then
    local ok = pcall(require("ledgermem.picker").show, results, open_in_scratch)
    if ok then
      return
    end
    -- fallthrough on failure
  end
  vim.ui.select(results, {
    prompt = string.format("LedgerMem (%d)", #results),
    format_item = function(item)
      local score = item.score and string.format(" [%.2f]", item.score) or ""
      return preview(item.content, 80) .. score
    end,
  }, function(choice)
    if choice then
      open_in_scratch(choice)
    end
  end)
end

local function get_visual_selection()
  local mode = vim.fn.mode()
  -- Yank the current visual selection into the `v` register safely. We snapshot
  -- and restore the register so this command does not clobber the user's named
  -- register state — previously a `:LedgerMemAdd` call would silently erase
  -- whatever they had stored under @v.
  --
  -- Match all three visual modes: charwise ("v"), linewise ("V"), and
  -- blockwise (CTRL-V == "\22"). The previous "[vV]" pattern silently
  -- dropped blockwise selections through to the `'<`/`'>` byte-range path,
  -- which produces a contiguous-text yank and corrupts column-aligned
  -- captures.
  if mode == "v" or mode == "V" or mode == "\22" then
    local prev = vim.fn.getreg("v")
    local prev_type = vim.fn.getregtype("v")
    vim.cmd('silent normal! "vy')
    local sel = vim.fn.getreg("v")
    vim.fn.setreg("v", prev, prev_type)
    return sel
  end
  -- Last visual selection.
  local _, srow, scol = unpack(vim.fn.getpos("'<"))
  local _, erow, ecol = unpack(vim.fn.getpos("'>"))
  if srow == 0 or erow == 0 then
    return ""
  end
  local lines = vim.api.nvim_buf_get_lines(0, srow - 1, erow, false)
  if #lines == 0 then
    return ""
  end
  if #lines == 1 then
    lines[1] = string.sub(lines[1], scol, ecol)
  else
    lines[1] = string.sub(lines[1], scol)
    lines[#lines] = string.sub(lines[#lines], 1, ecol)
  end
  return table.concat(lines, "\n")
end

function M.register()
  if registered then
    return
  end
  registered = true

  vim.api.nvim_create_user_command("LedgerMemSearch", function(opts)
    local query = opts.args
    if query == nil or query == "" then
      query = vim.fn.input("LedgerMem search > ")
    end
    if query == "" then
      return
    end
    safe_call(function()
      return require("ledgermem.client").search(query)
    end, show_results)
  end, { nargs = "?", desc = "Search LedgerMem" })

  vim.api.nvim_create_user_command("LedgerMemAdd", function(opts)
    local content = opts.args ~= "" and opts.args or get_visual_selection()
    if content == nil or content == "" then
      vim.notify("Nothing to add — pass text or make a selection.", vim.log.levels.WARN, { title = "LedgerMem" })
      return
    end
    safe_call(function()
      return require("ledgermem.client").add(content, {
        source = "neovim",
        file = vim.fn.expand("%:p"),
        filetype = vim.bo.filetype,
      })
    end, function(memory)
      vim.notify("Saved memory " .. (memory.id or ""):sub(1, 8), vim.log.levels.INFO, { title = "LedgerMem" })
    end)
  end, { nargs = "?", range = true, desc = "Add selection or argument to LedgerMem" })

  vim.api.nvim_create_user_command("LedgerMemRecent", function()
    safe_call(function()
      return require("ledgermem.client").recent()
    end, show_results)
  end, { desc = "Show recent LedgerMem entries" })

  vim.api.nvim_create_user_command("LedgerMemDelete", function(opts)
    local id = opts.args
    if id == "" then
      id = vim.fn.input("Memory ID > ")
    end
    if id == "" then
      return
    end
    safe_call(function()
      require("ledgermem.client").delete(id)
      return id
    end, function(deleted)
      vim.notify("Deleted memory " .. deleted:sub(1, 8), vim.log.levels.INFO, { title = "LedgerMem" })
    end)
  end, { nargs = "?", desc = "Delete a LedgerMem entry by ID" })
end

return M
