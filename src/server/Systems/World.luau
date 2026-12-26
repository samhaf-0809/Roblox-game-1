--!strict
-- Builds the street everyone shares, and a level in each player's lane: the
-- depot, the road, the finish and the scenery. Lanes lie side by side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))
local Props = require(Shared:WaitForChild("Props"))
local Themes = require(Shared:WaitForChild("Themes"))
local Works = require(script.Parent:WaitForChild("Works"))

type Theme = Themes.Theme

local rgb = Color3.fromRGB
local Smooth, Wood = Enum.Material.SmoothPlastic, Enum.Material.Wood

local World = {}

-- Everything below works in lane coordinates: the road runs from z = 0 towards negative Z.

-- A lane's own strip of land, from its left edge to its right edge.
local LEFT, RIGHT = Config.LANE_LEFT, Config.LANE_SPACING + Config.LANE_LEFT
local STREET, END, SIDE = Config.STREET_Z, Config.END_Z, 420 -- where the land ends, and how far it goes on either side

local part, prop, post, wedge = Props.part, Props.prop, Props.post, Props.wedge

local function textBoard(board: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- faces a player looking towards -Z
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.8)
	label.Position = UDim2.fromScale(0.03, 0.1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
end

local function arch(text: string, z: number, color: Color3, works: boolean?)
	if works then
		textBoard(Works.gantry(z, color), text)
		return
	end
	local half = Config.ROAD_WIDTH / 2 + 2.5
	for _, x in { -half, half } do
		part("Post", Vector3.new(2, 18, 2), CFrame.new(x, 9, z), color)
		part("Post", Vector3.new(3, 1.4, 3), CFrame.new(x, 0.7, z), rgb(44, 32, 66))
		prop(Vector3.one * 3, CFrame.new(x, 19.6, z), rgb(255, 214, 80), Enum.Material.Neon, Enum.PartType.Ball)
	end
	part("Board", Vector3.new(half * 2, 6.6, 1.2), CFrame.new(0, 17, z), rgb(44, 32, 66))
	textBoard(part("Board", Vector3.new(half * 2 - 1, 5.6, 1.4), CFrame.new(0, 17, z), color), text)
end

-- The yard where cargo waits, to the right of the road.
local DEPOT = { left = 21, right = 69, long = 54 }

-- The sea is one see-through sheet, cut away around the depot's dry dock,
-- with a low harbour wall where it meets the next lane.
local SEA_LEVEL = 0.6
local function sea(color: Color3, near: number, far: number)
	local function sheet(x1: number, x2: number, z1: number, z2: number)
		local s = prop(Vector3.new(x2 - x1, 0.2, z1 - z2), CFrame.new((x1 + x2) / 2, SEA_LEVEL - 0.1, (z1 + z2) / 2), color, Enum.Material.Glass)
		s.Transparency = 0.45
		s.Reflectance = 0.08
		s.CastShadow = false
	end
	sheet(LEFT, 21, near, far)
	sheet(DEPOT.right, RIGHT, near, -DEPOT.long / 2)
	sheet(21, RIGHT, -DEPOT.long / 2, far)
	for _, x in { LEFT + 1, RIGHT - 1 } do
		part("Quay", Vector3.new(2, 2, near - far), CFrame.new(x, 0, (near + far) / 2), rgb(190, 186, 178), Enum.Material.Concrete)
	end
end

-- A long smooth swell with foam along the top.
local function swell(z: number, height: number, width: number, theme: Theme)
	local radius = 24 -- a gentle slope, or long boats dig their nose in
	local body = part("Wave", Vector3.new(width, radius * 2, radius * 2), CFrame.new(0, height - radius, z), theme.road:Lerp(theme.sea :: Color3, 0.35), Smooth, Enum.PartType.Cylinder)
	body.CustomPhysicalProperties = PhysicalProperties.new(1, 0.9, 0)
	for i = -1, 1 do
		local foam = prop(Vector3.new(width / 3 - 1.5, 0.14, if i == 0 then 2.4 else 1.6), CFrame.new(i * width / 3, height + 0.03, z + i * 0.5), Color3.new(1, 1, 1))
		foam.Transparency = 0.15
	end
end

-- Starts a fresh folder of scenery in a lane, replacing what was there.
local function begin(base: CFrame, parent: Folder, name: string?): Folder
	local old = parent:FindFirstChild(name or "World")
	if old then
		old:Destroy()
	end
	local built = Instance.new("Folder")
	built.Name = name or "World"
	Props.into(base, built)
	return built
end

-- A big sign by the street that says whose lane this is.
local function sign(top: string, bottom: string, color: Color3)
	for _, x in { 30, 60 } do
		part("Post", Vector3.new(1.6, 14, 1.6), CFrame.new(x, 7, STREET + 3), rgb(44, 32, 66))
	end
	part("Sign", Vector3.new(38, 13, 1.2), CFrame.new(45, 17, STREET + 3), rgb(44, 32, 66))
	textBoard(part("Sign", Vector3.new(37, 7, 1.5), CFrame.new(45, 19.5, STREET + 3), color), top)
	textBoard(part("Sign", Vector3.new(37, 4, 1.5), CFrame.new(45, 13.4, STREET + 3), rgb(66, 50, 96)), bottom)
end

-- The street along the top of every lane, and the land around them.
function World.street(parent: Instance): { SpawnLocation }
	for _, name in { "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local built = Instance.new("Folder")
	built.Name = "Street"
	Props.into(CFrame.identity, built)
	local last = (Config.LANES - 1) * Config.LANE_SPACING + RIGHT
	local middle, wide = (LEFT + last) / 2, last - LEFT + SIDE * 2
	-- Only something to stand on. Each player's screen draws the land itself, to match
	-- the level they are looking at.
	local function floor(size: Vector3, at: CFrame)
		part("Floor", size, at, rgb(116, 196, 92)).Transparency = 1
	end
	floor(Vector3.new(wide, 6, 200), CFrame.new(middle, -3.2, STREET + 100))
	for _, x in { LEFT - SIDE / 2, last + SIDE / 2 } do
		floor(Vector3.new(SIDE, 6, STREET - END), CFrame.new(x, -3.2, (STREET + END) / 2))
	end
	-- Nobody can wander off: cliffs or a garden wall show where these stand.
	local out = Config.HILLS
	for _, x in { LEFT - out, last + out } do
		floor(Vector3.new(2, 120, STREET - END + 200), CFrame.new(x, 40, (STREET + END) / 2 + 100))
	end
	for _, z in { STREET + out + 26, END + 2 } do
		floor(Vector3.new(wide, 120, 2), CFrame.new(middle, 40, z))
	end
	part("Pavement", Vector3.new(last - LEFT + out * 2, 1, 40), CFrame.new(middle, -0.42, STREET + 24), rgb(214, 206, 196), Enum.Material.Pavement)
	for x = LEFT - out + 6, last + out - 6, 12 do
		prop(Vector3.new(6, 0.06, 1.2), CFrame.new(x, 0.1, STREET + 24), rgb(255, 196, 50))
	end
	local pads = {}
	for index = 1, Config.LANES do
		local pad = Instance.new("SpawnLocation")
		pad.Name = `Spawn{index}`
		pad.Anchored = true
		pad.Neutral = true
		pad.Size = Vector3.new(10, 0.4, 10)
		pad.CFrame = CFrame.new((index - 1) * Config.LANE_SPACING + 8, 0.2, STREET + 12)
		pad.Color = rgb(255, 138, 51)
		pad.Material = Smooth
		pad.TopSurface = Enum.SurfaceType.Smooth
		pad.Parent = built
		table.insert(pads, pad)
	end
	built.Parent = parent
	return pads
end

-- A platform left of the road with a stand for each rare find. Returns the pad
-- to collect cash from, and the top of every stand.
function World.showroom(base: CFrame, parent: Folder, owner: string, plaques: { string }): (Part, { CFrame })
	local built = begin(base, parent, "Showroom")
	local middle, top = -46, 0.9
	part("Platform", Vector3.new(42, 3, 42), CFrame.new(middle, top - 1.5, 4), rgb(66, 50, 96))
	part("Platform", Vector3.new(40, 0.2, 40), CFrame.new(middle, top + 0.05, 4), rgb(240, 236, 250), Enum.Material.Marble)
	for _, x in { -18, 18 } do
		part("Post", Vector3.new(1.4, 15, 1.4), CFrame.new(middle + x, top + 7.5, -15), rgb(44, 32, 66))
	end
	part("Sign", Vector3.new(38, 6, 1.2), CFrame.new(middle, top + 14, -15), rgb(44, 32, 66))
	textBoard(part("Sign", Vector3.new(37, 5, 1.5), CFrame.new(middle, top + 14, -15), rgb(166, 44, 255)), `{owner}'s showroom`)
	local stands = {}
	for index, plaque in plaques do
		local x, z = middle + ((index - 1) % 3 - 1) * 13, if index <= 3 then -9 else 4
		local filled = plaque ~= "Empty"
		part("Stand", Vector3.new(6, 2, 6), CFrame.new(x, top + 1, z), rgb(255, 255, 255))
		prop(Vector3.new(6.6, 0.4, 6.6), CFrame.new(x, top + 2.1, z), if filled then rgb(255, 196, 50) else rgb(170, 172, 186))
		textBoard(part("Plaque", Vector3.new(5.8, 1.3, 0.3), CFrame.new(x, top + 1, z + 3), if filled then rgb(66, 50, 96) else rgb(132, 136, 152)), plaque)
		stands[index] = base * CFrame.new(x, top + 2.3, z)
	end
	part("Pad", Vector3.new(11, 0.3, 9), CFrame.new(middle, top + 0.2, 18), rgb(44, 32, 66))
	local pad = part("Pad", Vector3.new(10, 0.4, 8), CFrame.new(middle, top + 0.3, 18), rgb(92, 222, 28), Enum.Material.Neon)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(12, 4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	gui.MaxDistance = 120
	gui.Parent = pad
	local amount = Instance.new("TextLabel")
	amount.Name = "Amount"
	amount.Size = UDim2.fromScale(1, 1)
	amount.BackgroundTransparency = 1
	amount.Font = Enum.Font.FredokaOne
	amount.TextScaled = true
	amount.TextColor3 = rgb(170, 255, 90)
	amount.Text = ""
	local stroke = Instance.new("UIStroke")
	stroke.Color = rgb(44, 32, 66)
	stroke.Thickness = 0.08
	stroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	stroke.Parent = amount
	amount.Parent = gui
	built.Parent = parent
	return pad, stands
end

-- A lane nobody has yet.
function World.vacant(base: CFrame, parent: Folder)
	local built = begin(base, parent)
	-- Seen through each player's own land, like the ground round the street.
	part("Floor", Vector3.new(RIGHT - LEFT, 6, STREET - END), CFrame.new((LEFT + RIGHT) / 2, -3.2, (STREET + END) / 2), rgb(116, 196, 92)).Transparency = 1
	sign("FREE LANE", "Invite a friend!", rgb(132, 136, 152))
	built.Parent = parent
end

function World.build(index: number, base: CFrame, parent: Folder, owner: string)
	local level = Levels.list[index]
	local theme = Themes[level.theme]
	local finish = -level.length
	local built = begin(base, parent)
	local width = Config.ROAD_WIDTH
	local near, far = if theme.works then STREET + 4 else STREET, finish - 130
	local wide, across = RIGHT - LEFT, (LEFT + RIGHT) / 2

	-- Ground and road are laid in stretches, leaving a pit under each bridge.
	local function stretch(from: number, to: number)
		local long, middle = from - to, (from + to) / 2
		if theme.works then
			-- Nothing lies under the road, so its puddles have room for reflections.
			for _, side in { { LEFT, -width / 2 - 1.4 }, { width / 2 + 1.4, RIGHT } } do
				part("Ground", Vector3.new(side[2] - side[1], 1, long), CFrame.new((side[1] + side[2]) / 2, -0.7, middle), theme.ground, theme.groundMaterial)
			end
		else
			part("Ground", Vector3.new(wide, 6, long), CFrame.new(across, -3.2, middle), theme.ground, theme.groundMaterial)
		end
		local road = part("Road", Vector3.new(width, 1, long), CFrame.new(0, -0.5, middle), theme.road, theme.roadMaterial)
		if theme.works and ReplicatedStorage:FindFirstChild("Scenery") then
			-- Seen only through the puddles, where nothing better is drawn: water. The grip stays.
			road.CustomPhysicalProperties = PhysicalProperties.new(theme.roadMaterial)
			road.Material, road.Color, road.Reflectance = Enum.Material.SmoothPlastic, rgb(30, 26, 32), 0.6
		end
	end
	local cursor = near
	local pits: { { from: number, to: number } } = {}
	for _, o in level.obstacles do
		if o.kind == "bridge" then
			local to = o.z - (o.length or 60)
			stretch(cursor, o.z)
			cursor = to
			table.insert(pits, { from = o.z, to = to })
			local long, middle, planks = o.z - to, (o.z + to) / 2, o.width or 20
			part("Road", Vector3.new(planks, 1, long), CFrame.new(0, -0.5, middle), if theme.works then rgb(52, 50, 52) else rgb(170, 118, 74), if theme.works then Enum.Material.DiamondPlate else Wood)
			if theme.works then
				Works.bridge(o.z, to, planks)
				Works.glow(o.z, to, LEFT, RIGHT)
			else
				for z = o.z - 4, to, -8 do
					prop(Vector3.new(planks + 1, 0.12, 1), CFrame.new(0, 0.02, z), rgb(126, 84, 52), Wood)
				end
			end
			prop(Vector3.new(wide, 2, long), CFrame.new(across, -26, middle), theme.pit, theme.pitMaterial)
			for _, z in { o.z, to } do
				prop(Vector3.new(wide, 24, 1), CFrame.new(across, -14, z), theme.soil or theme.ground, Enum.Material.Rock)
			end
			-- Wheels hanging off the side ride up this instead of jamming on the lip.
			local bank = wedge(Vector3.new(width, 4, 9), CFrame.new(0, -2.05, to + 4.5) * CFrame.Angles(0, math.pi, 0), theme.ground, theme.groundMaterial)
			bank.Name = "Bank"
			bank.CanCollide = true
			for _, x in { LEFT, RIGHT } do
				prop(Vector3.new(1, 26, long), CFrame.new(x, -13.2, middle), theme.soil or theme.ground, Enum.Material.Rock)
			end
		end
	end
	stretch(cursor, far)
	part("Ground", Vector3.new(wide, 6, far - END), CFrame.new(across, -3.2, (far + END) / 2), theme.ground, theme.groundMaterial)
	if theme.sea then
		sea(theme.sea, near, END)
	end

	for z = Config.START_Z, finish, -24 do
		local overPit = false
		for _, pit in pits do
			overPit = overPit or (z < pit.from + 6 and z > pit.to - 6)
		end
		if not overPit then
			if theme.sea then
				-- Little ripples instead of a painted line.
				for i = -1, 1 do
					prop(Vector3.new(4, 0.06, 0.5), CFrame.new(i * 11 + z % 7 - 3, SEA_LEVEL + 0.02, z + i * 5), Color3.new(1, 1, 1)).Transparency = 0.45
				end
			else
				prop(Vector3.new(if theme.works then 0.5 else 0.9, 0.05, 10), CFrame.new(0, 0.02, z), if theme.works then rgb(190, 146, 56) else Color3.new(1, 1, 1), if theme.works then Enum.Material.Concrete else Smooth)
			end
		end
	end

	-- Kerbs, then invisible slippery walls: the van scrapes along them and
	-- can't jump over. Bridges have neither.
	local function edge(from: number, to: number)
		if from <= to then
			return
		end
		for _, x in { -width / 2, width / 2 } do
			if theme.sea then
				-- A rope of floats.
				prop(Vector3.new(0.4, 0.4, from - to), CFrame.new(x, 0.9, (from + to) / 2), Color3.new(1, 1, 1), Enum.Material.Fabric)
				for z = from - 4, to, -10 do
					prop(Vector3.new(3.4, 1.8, 1.8), CFrame.new(x, 0.9, z) * CFrame.Angles(0, math.pi / 2, 0), if (from - z) // 10 % 2 == 0 then theme.edge else Color3.new(1, 1, 1), Smooth, Enum.PartType.Cylinder)
				end
			else
				local kerb = part("Kerb", Vector3.new(1.5, 3, from - to), CFrame.new(x, 0.6, (from + to) / 2), theme.edge, Enum.Material.Concrete)
				kerb.Transparency = if theme.works and ReplicatedStorage:FindFirstChild("Scenery") then 1 else 0 -- a model stands there
			end
			if theme.works and x < 0 then
				Works.barrier(from, to)
				Works.surface(from, to, Random.new(index * 31 + math.floor(from)))
			end
			local wall = part("RoadEdge", Vector3.new(1.6, 60, from - to), CFrame.new(x, 30, (from + to) / 2), theme.edge)
			wall.Transparency = 1
			wall.CanQuery = false
			wall.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1)
		end
	end
	if theme.works then
		Works.surface(near, Config.START_Z, Random.new(index))
		Works.edging(near, Config.START_Z)
	end
	cursor = Config.START_Z
	for _, pit in pits do
		edge(cursor, pit.from)
		cursor = pit.to
	end
	edge(cursor, far)
	part("EndWall", Vector3.new(width, 12, 2), CFrame.new(0, 6, far + 4), theme.edge)

	for _, o in level.obstacles do
		local height = o.height or 1
		if o.kind == "ramp" then
			local w = wedge(Vector3.new(width - 1.6, height, 22), CFrame.new(0, height / 2, o.z) * CFrame.Angles(0, math.pi, 0), theme.hazard, Enum.Material.Metal)
			w.Name = "Ramp"
			w.CanCollide = true
			w.CanTouch = true
			if theme.works then
				Works.ramp(o.z, height, width - 1.6)
			end
		elseif o.kind == "ice" then
			local long = o.length or 50
			local sheet = part("Ice", Vector3.new(width - 1.6, 0.2, long), CFrame.new(0, 0, o.z - long / 2), rgb(170, 226, 255), Enum.Material.Ice)
			sheet.Reflectance = 0.15
			sheet.CustomPhysicalProperties = PhysicalProperties.new(1, 0.04, 0, 100, 1)
		elseif o.kind == "wave" then
			swell(o.z, height, width - 1.6, theme)
		elseif o.kind ~= "bridge" then
			-- A wide cylinder sunk into the road so only `height` studs show.
			local radius = 4
			local across = if o.kind == "bump" then width - 1.6 else width / 2 - 0.8
			local x = if o.kind == "leftBump" then -width / 4 elseif o.kind == "rightBump" then width / 4 else 0
			part("Bump", Vector3.new(across, radius * 2, radius * 2), CFrame.new(x, height - radius, o.z), theme.hazard, if theme.sea then Wood elseif theme.works then Enum.Material.Concrete else Smooth, Enum.PartType.Cylinder)
			if theme.works then
				Works.hump(x, o.z, height, across, radius)
			end
		end
	end

	-- Scenery, the same every time a level loads.
	local random = Random.new(index * 97)
	if theme.works then
		Works.roadside(Config.START_Z, finish - 30, function(z, room)
			for _, pit in pits do
				if z < pit.from + room and z > pit.to - room then
					return false
				end
			end
			return true
		end, random)
	end
	for _, side in if theme.works then {} else { -1, 1 } do
		local z = if side == 1 then -60 else -44 -- clear of the depot and the showroom
		while z > far do
			local kind = theme.props[random:NextInteger(1, #theme.props)]
			local back = (Props.setback[kind] or 8) + random:NextNumber(0, 14)
			local x = side * (width / 2 + back)
			local clear = z < -80 or back < 60 -- keep the giants off the next lane's depot
			for _, pit in pits do
				clear = clear and not (z < pit.from + 16 and z > pit.to - 16)
			end
			if clear then
				-- Buildings face the road.
				Props.build[kind](CFrame.new(x, 0, z) * CFrame.Angles(0, side * math.pi / 2, 0), random)
			end
			z -= if (Props.setback[kind] or 0) > 20 then 34 else random:NextNumber(12, 22)
		end
	end

	-- The depot, with a warehouse behind it.
	local depth, yard = DEPOT.long, (DEPOT.left + DEPOT.right) / 2
	part("Depot", Vector3.new(DEPOT.right - DEPOT.left, 1, depth), CFrame.new(yard, -0.45, 0), if theme.works then rgb(128, 122, 116) else rgb(206, 198, 186), Enum.Material.Concrete)
	for _, x in { DEPOT.left + 0.5, DEPOT.right - 0.5 } do
		part("Rim", Vector3.new(1, 0.9, depth), CFrame.new(x, 0.45, 0), rgb(255, 196, 50))
	end
	for _, z in { -depth / 2 + 0.5, depth / 2 - 0.5 } do
		part("Rim", Vector3.new(DEPOT.right - DEPOT.left - 2, 0.9, 1), CFrame.new(yard, 0.45, z), rgb(255, 196, 50))
	end
	local house = CFrame.new(DEPOT.right + 14, 0, 0)
	if theme.works then
		Works.depot(house, CFrame.new(yard, 0, 0), DEPOT.right - DEPOT.left, depth)
	else
		prop(Vector3.new(24, 20, 56), house * CFrame.new(0, 10, 0), rgb(66, 128, 220))
		prop(Vector3.new(26, 2, 58), house * CFrame.new(0, 21, 0), rgb(44, 32, 66))
		for _, z in { -17, 0, 17 } do
			prop(Vector3.new(0.6, 13, 13), house * CFrame.new(-12.1, 6.5, z), rgb(230, 234, 244))
			prop(Vector3.new(4, 0.8, 14), house * CFrame.new(-13.6, 14, z), rgb(255, 138, 51))
		end
	end
	sign(owner, level.name, level.color)
	local bay = part("Bay", Vector3.new(16, 0.1, 30), CFrame.new(0, 0.01, 0), rgb(255, 196, 50))
	bay.CanCollide = false
	bay.CanQuery = false
	local inner = part("Bay", Vector3.new(15, 0.12, 29), CFrame.new(0, 0.01, 0), theme.road, theme.roadMaterial)
	inner.CanCollide = false
	inner.CanQuery = false

	arch(string.upper(level.name), Config.START_Z, level.color, theme.works)
	arch("DELIVERY", finish, rgb(60, 186, 100), theme.works)
	for i = 0, 7 do
		for row = 0, 1 do
			prop(Vector3.new(5, 0.08, 3), CFrame.new(-17.5 + i * 5, 0.03, finish + row * 3), if (i + row) % 2 == 0 then Color3.new(1, 1, 1) else rgb(30, 30, 38))
		end
	end

	built.Parent = parent
end

return World
