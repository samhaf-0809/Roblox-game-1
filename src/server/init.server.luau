--!strict
-- The only server entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script:WaitForChild("Systems")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in {
	-- client to server
	"GrabCargo", "AimCargo", "DropCargo", "RestartRun", "PickLevel", "BuyUpgrade", "BuyLevel", "BuyVehicle", "UseVehicle", "ClaimDaily", "ClaimJob", "Ready",
	"KeepFind", "SellFind", "CollectShowroom", "Admin",
	-- server to client
	"Profile", "Result", "Effect", "Notice",
} do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

local Progress = require(Systems:WaitForChild("Progress"))
Progress.prepare(remotes)
require(Systems:WaitForChild("Lanes")).start(remotes)
require(Systems:WaitForChild("Showroom")).start()
require(Systems:WaitForChild("Events")).start()
require(Systems:WaitForChild("Shop")).start()
require(Systems:WaitForChild("Admin")).start()
Progress.start()
