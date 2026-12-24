--!strict
-- The only server entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script:WaitForChild("Systems")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in {
	-- client to server
	"RotateCargo", "RestartRun", "PickLevel", "BuyUpgrade", "BuyLevel", "BuyVehicle", "UseVehicle", "ClaimDaily", "Ready",
	-- server to client
	"Profile", "Result", "Effect", "Notice",
} do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

require(Systems:WaitForChild("Progress")).start(remotes)
require(Systems:WaitForChild("Round")).start(remotes)
