-- Run on a Studio play server with the dev scripts. Uses a temporary cargo folder.
local server = game.ServerScriptService:FindFirstChild("DevSession") or game.ServerScriptService.Server
local Cargo = require(server.Systems.Cargo)
local Levels = require(game.ReplicatedStorage.Shared.Levels)
local folder = Instance.new("Folder")
folder:SetAttribute("Level", 1)
folder.Parent = workspace
local ok, result = pcall(function()
	local p = game.Players:GetPlayers()[1]
	local base = CFrame.new(p.Character.PrimaryPart.Position + Vector3.new(0, 18, 0))
	local cargo = Cargo.new(base, folder, function() return true end, function() end)
	local list = cargo.spawn(Levels.list[1], 123, 1)
	local function inside() return true end
	local a, b = list[1], list[2]
	cargo.grab(p, a.model, false)
	assert(cargo.holding(p) and #cargo.inside(inside) == 0, "held or anchored item counted")
	cargo.drop(p, base * CFrame.new(0, 5, 0))
	assert(#cargo.inside(inside) == 1, "dropped item missing")
	cargo.grab(p, b.model, false)
	local loaded = cargo.inside(inside)
	cargo.depart(p, loaded)
	assert(not cargo.holding(p) and #cargo.loadedItems() == 1)
	assert(#cargo.inside(inside) == 1 and cargo.inside(inside)[1] == a, "unloaded item counted")
	cargo.clear()
	local c = cargo.spawn(Levels.list[1], 777, 1)[1]
	cargo.grab(p, c.model, false)
	cargo.drop(p, base * CFrame.new(0, 5, 0))
	assert(#cargo.inside(inside) == 1, "new round did not reset eligibility")
	return "Passed held, anchored, dropped, departure, late cargo and next round"
end)
folder:Destroy()
assert(ok, result)
return result
