--!strict
-- Builds the depot, the road and the finish line.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local World = {}

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function sign(parent: Instance, text: string, z: number, color: Color3)
	local half = Config.ROAD_WIDTH / 2 + 2
	for _, x in { -half, half } do
		part(parent, "Post", Vector3.new(1, 16, 1), CFrame.new(x, 8, z), color, Enum.Material.SmoothPlastic)
	end
	local board = part(parent, "Board", Vector3.new(half * 2, 5, 1), CFrame.new(0, 17, z), color, Enum.Material.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- faces the player driving towards -Z
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
end

function World.build()
	-- A new Baseplate file has its own floor and spawn, which would clash.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "World"
	folder.Parent = workspace

	local far, near = Config.FINISH_Z - 150, 80
	local length, middle = near - far, (near + far) / 2
	local width = Config.ROAD_WIDTH
	local grass, tarmac = Color3.fromRGB(104, 168, 84), Color3.fromRGB(82, 84, 92)

	part(folder, "Ground", Vector3.new(400, 4, length), CFrame.new(0, -2.2, middle), grass, Enum.Material.Grass)
	part(folder, "Road", Vector3.new(width, 1, length), CFrame.new(0, -0.5, middle), tarmac, Enum.Material.Asphalt)
	part(folder, "Depot", Vector3.new(30, 1, 44), CFrame.new(35, -0.5, 0), Color3.fromRGB(190, 180, 165), Enum.Material.Concrete)

	-- A low rim stops the balls rolling off the depot.
	for _, rim in {
		{ x = 20.5, z = 0, sx = 1, sz = 44 },
		{ x = 49.5, z = 0, sx = 1, sz = 44 },
		{ x = 35, z = -21.5, sx = 28, sz = 1 },
		{ x = 35, z = 21.5, sx = 28, sz = 1 },
	} do
		part(folder, "Rim", Vector3.new(rim.sx, 0.8, rim.sz), CFrame.new(rim.x, 0.4, rim.z), Color3.fromRGB(150, 140, 125), Enum.Material.Concrete)
	end

	for z = Config.START_Z, Config.FINISH_Z, -24 do
		local dash = part(folder, "Dash", Vector3.new(0.8, 0.04, 10), CFrame.new(0, 0.02, z), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		dash.CanCollide = false
		dash.CanQuery = false
	end

	-- Kerbs so the van can't casually drive round the bumps.
	for _, x in { -width / 2, width / 2 } do
		local long, centre = Config.START_Z - far, (Config.START_Z + far) / 2
		part(folder, "Kerb", Vector3.new(1.5, 3, long), CFrame.new(x, 1, centre), Color3.fromRGB(235, 235, 235), Enum.Material.Concrete)
		-- An invisible, slippery wall: the van scrapes along it and can't jump over.
		local wall = part(folder, "RoadEdge", Vector3.new(1.6, 60, long), CFrame.new(x, 30, centre), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1)
	end

	part(folder, "EndWall", Vector3.new(width, 12, 2), CFrame.new(0, 6, far + 4), Color3.fromRGB(52, 160, 90), Enum.Material.Concrete)

	local warning = Color3.fromRGB(245, 180, 40)
	for _, o in Config.OBSTACLES do
		if o.kind == "ramp" then
			local wedge = Instance.new("WedgePart")
			wedge.Name = "Ramp"
			wedge.Anchored = true
			wedge.Size = Vector3.new(width, o.height, 22)
			-- A wedge rises towards its own +Z, so turn it to rise towards -Z.
			wedge.CFrame = CFrame.new(0, o.height / 2, o.z) * CFrame.Angles(0, math.pi, 0)
			wedge.Color = warning
			wedge.Material = Enum.Material.Metal
			wedge.Parent = folder
		else
			-- A wide cylinder sunk into the road so only `height` studs show.
			local radius = 4
			local across = if o.kind == "bump" then width else width / 2
			local x = if o.kind == "leftBump" then -width / 4 elseif o.kind == "rightBump" then width / 4 else 0
			local bump = part(folder, "Bump", Vector3.new(across, radius * 2, radius * 2), CFrame.new(x, o.height - radius, o.z), warning, Enum.Material.Asphalt)
			bump.Shape = Enum.PartType.Cylinder
		end
	end

	sign(folder, "PACK THE VAN", Config.START_Z, Color3.fromRGB(52, 110, 200))
	sign(folder, "DELIVERY", Config.FINISH_Z, Color3.fromRGB(52, 160, 90))

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "DepotSpawn"
	spawnPad.Anchored = true
	spawnPad.Neutral = true
	spawnPad.Size = Vector3.new(8, 0.4, 8)
	spawnPad.CFrame = CFrame.new(16, 0.2, 20)
	spawnPad.Color = Color3.fromRGB(52, 110, 200)
	spawnPad.Parent = folder
end

return World
