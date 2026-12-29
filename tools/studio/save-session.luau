-- Run in Studio's Edit command bar. This unparented copy never calls Data.start.
local source = game:GetService("ScriptEditorService"):GetEditorSource(game.ServerScriptService.Server.Systems.Data)
local module = Instance.new("ModuleScript")
module.Source = source:gsub("return Data%s*$", [[
Data._save = save
Data._set = function(mock) store = mock end
return Data
]])
local data = require(module)
module:Destroy()

local record
local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copy(v)
	end
	return result
end
local mock = {}
local writes, failures = 0, 0
local pause = false
function mock:UpdateAsync(key, transform)
	assert(key == "player_1")
	writes += 1
	if failures > 0 then
		failures -= 1
		error("simulated outage")
	end
	if pause then
		repeat task.wait() until not pause
	end
	local updated = transform(copy(record))
	if updated then
		record = copy(updated)
	end
	return updated
end

data._set(mock)
local player = { UserId = 1, Parent = true }
local first = assert(data.load(player))
local id = record.owner
first.cash = 100
pause = true
task.spawn(data.saveNow, player)
assert(writes == 2)
first.cash = 200
task.spawn(data._save, player, true)
task.spawn(data._save, player, true)
assert(not data.saveNow(player))
assert(writes == 2, "overlapping writes")
pause = false
local function waitForRelease()
	local deadline = os.clock() + 5
	while data.get(player) and os.clock() < deadline do
		task.wait()
	end
	assert(not data.get(player) and not record.owner)
end
waitForRelease()
assert(writes == 3 and record.profile.cash == 200, "expected exactly one final save")

local key = "player_1"
local stale = table.clone(first)
stale.cash = 100
assert(not data.write(mock, key, id, os.time(), stale, false), "old save reclaimed released record")
local second = assert(data.load(player))
assert(record.owner ~= id and second.cash == 200)
assert(not data.write(mock, key, id, os.time(), stale, true), "old session released new claim")

data.test(player)
second.cash = 999
assert(data.saveNow(player) and record.profile.cash == 200, "test money persisted")
data.restore(player)
data.get(player).cash = 300
failures = 4
assert(data._save(player, true), "failed to recover after outage")
assert(record.profile.cash == 300 and not record.owner)

local third = assert(data.load(player))
third.safeRuns = 4
data.setMissingCargo(player, true)
assert(data.saveNow(player) and record.profile.safeRuns == 4)
data.setMissingCargo(player, false)
assert(data._save(player, true) and record.profile.safeRuns == 4)
assert(data.load(player))
data.setMissingCargo(player, true)
assert(data._save(player, true) and record.profile.safeRuns == 0)
third = assert(data.load(player))
local previous = record.owner
assert(data.claim(mock, key, "other", record.time + 181))
assert(not data.write(mock, key, previous, os.time(), third, false))
function player:Kick()
	self.kicked = true
end
assert(not data.saveNow(player))
assert(record.owner == "other" and player.kicked and not data.get(player))
return "Passed overlap, duplicate close, rollback, rejoin, test money, outage and lost claim"
