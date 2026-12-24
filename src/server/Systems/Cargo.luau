--!strict
-- Spawns the things to pack and lets players drag them around.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

export type Item = { part: Part, name: string, value: number }

local Cargo = {}

local folder = Instance.new("Folder")
folder.Name = "Cargo"
folder.Parent = workspace

local items: { Item } = {}
local detectors: { DragDetector } = {}
local held: { [Player]: Part } = {}
local turns: { [Part]: CFrame } = {}

local function label(part: Part, def: Config.CargoDef)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(130, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, math.max(def.size.X, def.size.Y, def.size.Z) / 2 + 1, 0)
	gui.MaxDistance = 45
	gui.Parent = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextSize = 16
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = `{def.name}  ${def.value}`
	text.Parent = gui
end

-- How far the part reaches below its centre at this rotation.
local function halfHeight(size: Vector3, rotation: CFrame): number
	return (math.abs(rotation.RightVector.Y) * size.X + math.abs(rotation.UpVector.Y) * size.Y + math.abs(rotation.LookVector.Y) * size.Z) / 2
end

local function makeDraggable(part: Part)
	local detector = Instance.new("DragDetector")
	detector.DragStyle = Enum.DragDetectorDragStyle.Scriptable
	detector.ResponseStyle = Enum.DragDetectorResponseStyle.Physical
	detector.MaxActivationDistance = 45
	detector.Parent = part

	-- Carried items float above the van's walls, straight under the cursor, so
	-- they drop into the van instead of jamming against its side.
	detector:SetDragStyleFunction(function(cursorRay: Ray): CFrame?
		local origin, direction = cursorRay.Origin, cursorRay.Direction.Unit
		local ignore: { Instance } = { part }
		for player in held do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(origin, direction * 150, params)
		if not hit then
			return nil
		end
		local point = hit.Position
		if point.Y < Config.CARRY_HEIGHT and origin.Y > Config.CARRY_HEIGHT then
			point = origin + direction * ((Config.CARRY_HEIGHT - origin.Y) / direction.Y)
		end
		local rotation = turns[part]
		return CFrame.new(point + Vector3.yAxis * (halfHeight(part.Size, rotation) + 0.3)) * rotation
	end)

	detector.DragStart:Connect(function(player: Player)
		held[player] = part
		turns[part] = part.CFrame.Rotation
	end)
	detector.DragEnd:Connect(function(player: Player)
		held[player] = nil
	end)
	table.insert(detectors, detector)
end

function Cargo.spawn()
	for index, def in Config.CARGO do
		local part = Instance.new("Part")
		part.Name = def.name
		part.Shape = def.shape
		part.Size = def.size
		part.Color = def.color
		part.Material = Enum.Material.SmoothPlastic
		part.CustomPhysicalProperties = PhysicalProperties.new(Config.CARGO_DENSITY, 0.5, 0.25)
		-- Two columns on the depot floor, beside the van.
		local column, row = (index - 1) % 2, (index - 1) // 2
		part.CFrame = CFrame.new(27 + column * 11, def.size.Y / 2 + 0.1, -16 + row * 8)
		turns[part] = part.CFrame.Rotation
		label(part, def)
		makeDraggable(part)
		part.Parent = folder
		table.insert(items, { part = part, name = def.name, value = def.value })
	end
end

function Cargo.clear()
	folder:ClearAllChildren()
	table.clear(items)
	table.clear(detectors)
	table.clear(held)
	table.clear(turns)
end

function Cargo.setDraggable(enabled: boolean)
	for _, detector in detectors do
		detector.Enabled = enabled
	end
end

function Cargo.inside(contains: (Vector3) -> boolean): { Item }
	local found = {}
	for _, entry in items do
		if entry.part.Parent and contains(entry.part.Position) then
			table.insert(found, entry)
		end
	end
	return found
end

-- The driver simulates the van, so they must simulate its load too or the
-- items jitter through the floor.
function Cargo.giveTo(player: Player?, loaded: { Item })
	for _, entry in loaded do
		if entry.part:CanSetNetworkOwnership() then
			entry.part:SetNetworkOwner(player)
		end
	end
end

function Cargo.rotateHeld(player: Player)
	local part = held[player]
	if part and turns[part] then
		-- Turn a quarter around, tipping over as well so every side can face down.
		turns[part] = CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0) * turns[part]
	end
end

function Cargo.forget(player: Player)
	held[player] = nil
end

return Cargo
