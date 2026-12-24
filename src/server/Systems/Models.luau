--!strict
-- Fetches the uploaded Blender parts once, then hands out copies.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Body = require(Shared:WaitForChild("VehicleBody"))
local Meshes = require(Shared:WaitForChild("VehicleMeshes"))

local Models = {}

local originals = Instance.new("Folder")
originals.Name = "VehicleMeshes"
local complete = false

-- Waits for all of them. If any won't load, every vehicle stays plain.
function Models.load()
	local waiting, failed = 0, false
	for name, id in Meshes do
		waiting += 1
		task.spawn(function()
			local ok, result = pcall(function()
				return AssetService:CreateMeshPartAsync(Content.fromAssetId(id), { CollisionFidelity = Enum.CollisionFidelity.Box })
			end)
			if ok then
				local part = result :: MeshPart
				part.Name = name
				part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
				part.Massless = true
				part.Parent = originals
			else
				warn(`Couldn't load {name}: {result}`)
				failed = true
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
	complete = not failed and next(Meshes) ~= nil
	originals.Parent = ReplicatedStorage -- the shop draws them too
end

function Models.ready(): boolean
	return complete
end

function Models.make(mesh: Body.Mesh): BasePart
	local part = (originals:FindFirstChild(mesh.mesh) :: MeshPart):Clone()
	part.Size = mesh.size
	part.Color = mesh.color
	part.Material = mesh.material
	part.Transparency = mesh.clear
	return part
end

return Models
