--- Shared bootstrap for plenary.busted / Neovim headless spec runs.
---
--- Run with:
---   nvim --headless -u NONE -c "set rtp+=." -c "lua require('plenary.busted')" \
---        -c "PlenaryBustedDirectory tests/ {minimal_init = 'tests/spec_helper.lua'}"
---
--- We deliberately stay inside the Neovim Lua runtime so vim.json, vim.system,
--- and vim.uri_encode are real and we test the actual integration shape.

vim.opt.rtp:prepend(vim.fn.getcwd())

-- Stub HTTP so tests never hit the network.
local fake = {
  search_response = vim.json.encode({ { id = "m1", content = "hello world", createdAt = "2026-01-01" } }),
  add_response = vim.json.encode({ id = "m2", content = "saved", createdAt = "2026-01-01" }),
  exit_code = 0,
  last_args = nil,
  last_body_idx = nil,
}

vim.system = function(args, _opts)
  fake.last_args = args
  return {
    wait = function()
      local response = fake.search_response
      for i, a in ipairs(args) do
        if a == "--data-binary" and args[i + 1] then
          fake.last_body_idx = i + 1
          if args[i + 1]:match('"content"') then
            response = fake.add_response
          end
        end
      end
      return { code = fake.exit_code, stdout = response, stderr = "" }
    end,
  }
end

_G.__ledgermem_fake__ = fake
