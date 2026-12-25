--!strict
-- What you see in the puddles. Roblox only mirrors the sky, so an upside-down
-- copy of everything by the road hangs under it, showing through the gaps in the
-- road's texture. The vehicle, its cargo and nearby players are copied every frame.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Lane = require(script.Parent:WaitForChild("Lane"))

local Reflect = {}

local AHEAD, BEHIND, BESIDE = 230, 50, 44 -- how far from the camera things are mirrored
local BATCH = 25 -- copies made a frame, so nothing stutters
local MOVING = 140 -- the most moving parts that are mirrored
local DEEP = Color3.fromRGB(40, 32, 34)
local SLOW = 1 / 27 -- a frame time no phone should be pushed past

local holder = Instance.new("Folder")
holder.Name = "Reflections"

local standing: { BasePart } = {} -- what could be mirrored, by the lane on screen
local copies: { [BasePart]: BasePart } = {}
local moving: { [BasePart]: BasePart } = {}
local hidden: { BasePart } = {} -- the plain road under the textured one
local shownWorld: Instance? = nil
local stale = false
local middle = 0
local pace, tired = 1 / 60, 0
local allowed = true

-- Upside down about the road. One axis is flipped back, or it would be inside
-- out: nearly everything here is the same on its left and right.
local function mirror(cf: CFrame): CFrame
	local p, r, u, b = cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector
	return CFrame.fromMatrix(Vector3.new(p.X, -p.Y, p.Z), Vector3.new(-r.X, r.Y, -r.Z), Vector3.new(u.X, -u.Y, u.Z), Vector3.new(b.X, -b.Y, b.Z))
end

local function copy(part: BasePart): BasePart?
	local was = part.Archivable
	part.Archivable = true
	local made = part:Clone()
	part.Archivable = was
	if not made then
		return nil
	end
	for _, child in made:GetChildren() do
		if not (child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh") or child:IsA("Decal")) then
			child:Destroy()
		end
	end
	made.Name = "Reflection"
	made.Anchored, made.CanCollide, made.CanTouch, made.CanQuery, made.CastShadow = true, false, false, false, false
	made.CFrame = mirror(part.CFrame)
	made.Parent = holder
	return made
end

local function screen(size: Vector3, position: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Screen"
	p.Size, p.Position, p.Color, p.Material = size, position, DEEP, Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = holder
	return p
end

local function clear()
	holder:ClearAllChildren()
	table.clear(copies)
	table.clear(moving)
	for _, road in hidden do
		road.LocalTransparencyModifier = 0
	end
	table.clear(hidden)
	table.clear(standing)
end

local function survey(world: Instance)
	clear()
	middle = Lane.middle()
	local puddles = false
	for _, part in world:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		if part.Name == "Road" then
			table.insert(hidden, part)
		elseif part.Name == "roadA" or part.Name == "roadB" then
			puddles = true
		elseif part.Transparency < 1 and part.Name ~= "Ground" and math.abs(part.Position.X - middle) < BESIDE and part.Position.Y + part.Size.Magnitude / 2 > 0.8 and part.Position.Y > -1 then
			table.insert(standing, part)
		end
	end
	if not puddles then
		table.clear(hidden)
		table.clear(standing)
		return
	end
	for index = #hidden, 1, -1 do
		-- A bridge's deck has no puddles.
		if hidden[index].Size.X < 39 then
			table.remove(hidden, index)
		end
	end
	for _, road in hidden do
		road.LocalTransparencyModifier = 1
	end
	-- Under each stretch of road, a dark box to see it all against, and a film of
	-- water over the top, which mirrors the real sky.
	for _, road in hidden do
		local z, long = road.Position.Z, road.Size.Z
		screen(Vector3.new(50, 1, long), Vector3.new(middle, -33, z))
		for _, side in { -1, 1 } do
			screen(Vector3.new(0.4, 32, long), Vector3.new(middle + side * 21.9, -17.5, z))
			screen(Vector3.new(50, 32, 0.4), Vector3.new(middle, -17.5, z + side * (long / 2 - 0.4)))
		end
		local water = screen(Vector3.new(38.8, 0.05, long), Vector3.new(middle, -0.08, z))
		water.Name, water.Material = "Water", Enum.Material.SmoothPlastic
		water.Transparency, water.Reflectance, water.Color = 0.5, 1, Color3.fromRGB(60, 50, 56)
	end
end

local function near(z: number, eye: number): boolean
	return z < eye + BEHIND and z > eye - AHEAD
end

-- Copies what has come into range and drops what has left it.
local function tend(eye: number)
	local made = 0
	for _, part in standing do
		local z = part.Position.Z
		local wanted = near(z, eye) or (part.Size.Z > 60 and near(math.clamp(eye, z - part.Size.Z / 2, z + part.Size.Z / 2), eye))
		local have = copies[part]
		if wanted and not have and made < BATCH then
			local new = copy(part)
			if new then
				copies[part] = new
				made += 1
			end
		elseif have and not wanted then
			have:Destroy()
			copies[part] = nil
		end
	end
end

local function gather(lane: Instance)
	local seen: { [BasePart]: boolean } = {}
	local count = 0
	local function take(root: Instance?)
		if not root then
			return
		end
		for _, part in root:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 and part.Position.Y > -0.5 and count < MOVING then
				local x = math.abs(part.Position.X - middle)
				if x < 21 then
					seen[part] = true
					count += 1
					if not moving[part] then
						moving[part] = copy(part) :: any
					end
				end
			end
		end
	end
	take(lane:FindFirstChild("Van"))
	for _, player in Players:GetPlayers() do
		take(player.Character)
	end
	take(lane:FindFirstChild("Cargo"))
	for part, twin in moving do
		if not seen[part] then
			twin:Destroy()
			moving[part] = nil
		end
	end
end

local function follow()
	local parts, places = {}, {}
	for part, twin in moving do
		table.insert(parts, twin)
		table.insert(places, mirror(part.CFrame))
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Off for good on a device that can't keep up, or set to low graphics.
local function fits(): boolean
	local ok, level = pcall(function()
		return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
	end)
	return allowed and not (ok and level >= 1 and level <= 3)
end

function Reflect.start()
	holder.Parent = workspace
	local since, listener = 0, nil :: RBXScriptConnection?
	RunService.RenderStepped:Connect(function(step)
		pace += (step - pace) * 0.03
		since += step
		if since > 0.4 then
			local lane = Lane.folder()
			local world = lane and lane:FindFirstChild("World")
			tired = if next(copies) and pace > SLOW then tired + since else 0
			if tired > 6 then
				allowed = false
			end
			if not fits() then
				world = nil
			end
			since = 0
			if world ~= shownWorld or stale then
				stale = false
				shownWorld = world
				if listener then
					listener:Disconnect()
				end
				if world then
					survey(world)
					listener = world.DescendantAdded:Connect(function()
						stale = true
					end)
				else
					clear()
				end
			end
			if lane and #standing > 0 then
				gather(lane)
			end
		end
		if #standing > 0 then
			tend(workspace.CurrentCamera.CFrame.Position.Z)
			follow()
		end
	end)
end

return Reflect
