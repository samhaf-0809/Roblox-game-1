--!strict
-- The only server entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script:WaitForChild("Systems")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in { "RotateCargo", "RestartRun" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end

require(Systems:WaitForChild("World")).build()
require(Systems:WaitForChild("Round")).start(remotes)

remotes.Parent = ReplicatedStorage
