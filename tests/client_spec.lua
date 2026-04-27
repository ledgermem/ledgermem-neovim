--- Tests for ledgermem.client (run via plenary.busted).
local client = require("ledgermem.client")
local ledgermem = require("ledgermem")

describe("ledgermem.client", function()
  before_each(function()
    ledgermem.setup({
      api_key = "test-key",
      workspace_id = "ws-1",
      endpoint = "https://api.test.local",
      default_limit = 5,
    })
  end)

  it("builds curl args with the bearer header and POST body", function()
    local args = client._build_curl_args(
      "POST",
      "https://api.test.local/v1/search",
      { "Authorization: Bearer test-key", "Content-Type: application/json" },
      '{"query":"hi"}',
      15000
    )
    assert.equals("curl", args[1])
    local joined = table.concat(args, " ")
    assert.is_truthy(joined:find("Authorization: Bearer test%-key"))
    assert.is_truthy(joined:find("https://api.test.local/v1/search"))
    assert.is_truthy(joined:find('-X POST'))
  end)

  it("search() returns parsed memories from the stubbed HTTP layer", function()
    local results = client.search("hello")
    assert.equals(1, #results)
    assert.equals("m1", results[1].id)
    assert.equals("hello world", results[1].content)
  end)

  it("add() returns the created memory", function()
    local memory = client.add("save me", { source = "test" })
    assert.equals("m2", memory.id)
    assert.equals("saved", memory.content)
  end)

  it("missing api_key raises a clear error", function()
    ledgermem.config.api_key = nil
    local ok, err = pcall(client.search, "x")
    assert.is_false(ok)
    assert.is_truthy(tostring(err):find("api_key"))
  end)
end)
