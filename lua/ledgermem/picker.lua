--- Optional Telescope picker for LedgerMem search results.
--- Falls back to vim.ui.select() automatically when telescope is unavailable.
local M = {}

local function ensure_telescope()
  local ok_p, pickers = pcall(require, "telescope.pickers")
  local ok_f, finders = pcall(require, "telescope.finders")
  local ok_c, conf = pcall(require, "telescope.config")
  local ok_a, actions = pcall(require, "telescope.actions")
  local ok_s, action_state = pcall(require, "telescope.actions.state")
  if not (ok_p and ok_f and ok_c and ok_a and ok_s) then
    error("Telescope is not installed")
  end
  return pickers, finders, conf.values, actions, action_state
end

local function preview_line(item)
  local first = (item.content or ""):match("([^\n]*)") or ""
  if #first > 80 then
    first = first:sub(1, 77) .. "..."
  end
  local score = item.score and string.format(" [%.2f]", item.score) or ""
  return first .. score
end

--- Show LedgerMem results in a Telescope picker.
---@param results table[]
---@param on_select fun(item: table)
function M.show(results, on_select)
  local pickers, finders, conf, actions, action_state = ensure_telescope()

  pickers.new({}, {
    prompt_title = "LedgerMem",
    finder = finders.new_table({
      results = results,
      entry_maker = function(item)
        return {
          value = item,
          display = preview_line(item),
          ordinal = item.content or "",
        }
      end,
    }),
    sorter = conf.generic_sorter({}),
    attach_mappings = function(prompt_bufnr, _)
      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if entry and entry.value and on_select then
          on_select(entry.value)
        end
      end)
      return true
    end,
  }):find()
end

return M
