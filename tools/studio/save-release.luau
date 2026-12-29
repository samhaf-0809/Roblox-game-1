-- Run in Studio's Edit command bar. Uses only an in-memory record.
local data = require(game.ServerScriptService.Server.Systems.Data)
local record
local mock = {}
function mock:UpdateAsync(key, transform)
    assert(key == "test")
    local updated = transform(record)
    if updated then
        record = updated
    end
    return updated
end

local first = assert(data.claim(mock, "test", "A", 1))
first.cash = 100
local final = table.clone(first)
final.cash = 200
assert(data.write(mock, "test", "A", 5, final, true))

-- An older autosave finishes after the player has left.
local accepted = data.write(mock, "test", "A", 4, first, false)
local nextProfile, problem = data.claim(mock, "test", "B", 6)
assert(not accepted and nextProfile and nextProfile.cash == 200,
    `Delayed write accepted={accepted}, cash={record.profile.cash}, next join={problem or "ok"}`)
print("Released save stayed intact")
