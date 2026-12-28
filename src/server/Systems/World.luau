--!strict
-- Builds the street everyone shares, and a level in each player's lane: the
-- depot, the road, the finish and the scenery. Layout.luau says where they stand.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dressing = require(Shared:WaitForChild("Dressing"))
local Layout = require(Shared:WaitForChild("Layout"))
local Levels = require(Shared:WaitForChild("Levels"))
local Props = require(Shared:WaitForChild("Props"))
local Themes = require(Shared:WaitForChild("Themes"))

type Theme = Themes.Theme

local rgb = Color3.fromRGB
local Smooth, Wood = Enum.Material.SmoothPlastic, Enum.Material.Wood

local World = {}

-- Everything below works in lane coordinates: the road runs from z = 0 towards negative Z.

-- A lane's own strip of land, from its left edge to its right edge.
local LEFT, RIGHT = Config.LANE_LEFT, Config.LANE_SPACING + Config.LANE_LEFT
local STREET, END = Config.STREET_Z, Config.END_Z -- where the land ends, at the front and the back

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

-- High enough for a monster truck piled up with cargo.
local function arch(text: string, z: number, color: Color3)
	local half = Config.ROAD_WIDTH / 2 + 2.5
	for _, x in { -half, half } do
		part("Post", Vector3.new(2, 23, 2), CFrame.new(x, 11.5, z), color)
		part("Post", Vector3.new(3, 1.4, 3), CFrame.new(x, 0.7, z), rgb(44, 32, 66))
		prop(Vector3.one * 3, CFrame.new(x, 24.6, z), rgb(255, 214, 80), Enum.Material.Neon, Enum.PartType.Ball)
	end
	part("Board", Vector3.new(half * 2, 6.6, 1.2), CFrame.new(0, 22, z), rgb(44, 32, 66))
	textBoard(part("Board", Vector3.new(half * 2 - 1, 5.6, 1.4), CFrame.new(0, 22, z), color), text)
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

-- Closes one side of the road (-1 is the left) as far in as `reach`. It slants away
-- from whoever is coming, so a vehicle that hits it slides along to the gap.
local function barrier(side: number, z: number, reach: number, width: number, theme: Theme)
	local deep = reach * 1.2
	local from = Vector3.new(side * width / 2, 0, z + deep / 2)
	local to = Vector3.new(side * (width / 2 - reach), 0, z - deep / 2)
	local along = CFrame.lookAt((from + to) / 2, to)
	local long = (to - from).Magnitude
	-- What stops them is slippery, and tall so there is no ledge to get stranded on. A
	-- driver who jumps high enough goes over it all the same (see the player's Rollers.luau).
	local wall = part("RoadEdge", Vector3.new(1.6, 40, long), along * CFrame.new(0, 20, 0), theme.hazard)
	wall:AddTag("Barrier")
	wall.CollisionGroup = "Barrier"
	wall.Transparency = 1
	wall.CanQuery = false
	wall.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1)
	prop(Vector3.new(1.4, 1.2, long), along * CFrame.new(0, 0.6, 0), rgb(70, 66, 90))
	local count = math.max(3, math.floor(long / 3.4 + 0.5))
	for i = 1, count do
		local color = if i % 2 == 0 then Color3.new(1, 1, 1) else rgb(255, 70, 60)
		prop(Vector3.new(1.2, 3.4, long / count), along * CFrame.new(0, 2.9, long / 2 - (i - 0.5) * long / count), color)
	end
	-- A lit post on the end marks where the gap starts.
	prop(Vector3.new(6.4, 2.2, 2.2), CFrame.new(to) * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(70, 66, 90), Smooth, Enum.PartType.Cylinder)
	prop(Vector3.one * 3, CFrame.new(to) * CFrame.new(0, 7.4, 0), rgb(255, 190, 40), Enum.Material.Neon, Enum.PartType.Ball)
end

-- Only builds it, on a striped track so it can be seen coming. Every player's own
-- screen moves it, by the same clock (see the player's Rollers.luau).
local function roller(z: number, seconds: number, width: number, theme: Theme)
	for i = 0, 9 do
		local at = CFrame.new(-width / 2 + 2 + i * (width - 4) / 9, 0.03, z)
		prop(Vector3.new(2.4, 0.08, 7), at * CFrame.Angles(0, 0.6, 0), if i % 2 == 0 then rgb(255, 196, 40) else rgb(44, 32, 66))
	end
	local model, rolls = Props.roller(theme.roller or "boulder", CFrame.new(0, Props.ROLLER, z))
	model:SetAttribute("Reach", width / 2 - Props.ROLLER - 1)
	model:SetAttribute("Seconds", seconds)
	model:SetAttribute("Rolls", rolls)
	local home = model:GetPivot()
	model:SetAttribute("Home", home)
	for _, piece in model:GetChildren() do
		if piece:IsA("BasePart") then
			piece:SetAttribute("Place", home:ToObjectSpace(piece.CFrame))
		end
	end
	model:AddTag("Roller")
	Props.keep(model)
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

-- The road everyone shares, and the limits of the land around it.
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
	-- Only something to stand on. Each player's screen draws the land itself, to match
	-- the level they are looking at.
	local function floor(size: Vector3, at: CFrame)
		part("Floor", size, at, rgb(116, 196, 92)).Transparency = 1
	end
	local left, right, middle = Layout.LEFT, Layout.RIGHT, Layout.MIDDLE
	local out = Config.HILLS
	local wide, across = right - left + out * 2, (left + right) / 2
	for _, side in Layout.sides do
		Props.into(side, built)
		for _, x in { left - out / 2, right + out / 2 } do
			floor(Vector3.new(out, 6, STREET - END), CFrame.new(x, -3.2, (STREET + END) / 2))
		end
		-- Nobody gets past these: a tall wall and the tunnels show where they stand.
		for _, x in { left - out, right + out } do
			floor(Vector3.new(2, 120, middle - END), CFrame.new(x, 40, (middle + END) / 2))
		end
		floor(Vector3.new(wide, 120, 2), CFrame.new(across, 40, END + 2))
		local walk = Config.SIDEWALK
		part("Sidewalk", Vector3.new(wide, 3, walk), CFrame.new(across, -1.15, STREET + walk / 2), rgb(214, 206, 196), Enum.Material.Pavement)
		part("Curb", Vector3.new(wide, 3, 1), CFrame.new(across, -1.1, STREET + walk - 0.5), rgb(240, 236, 228), Enum.Material.Concrete)
	end
	Props.into(CFrame.identity, built)
	part("Street", Vector3.new(wide, 3, Config.STREET_ROAD), CFrame.new(across, -1.5, middle), rgb(92, 96, 110), Enum.Material.Asphalt)
	for x = left - out + 6, right + out - 6, 14 do
		prop(Vector3.new(7, 0.06, 1), CFrame.new(x, 0.02, middle), rgb(255, 196, 50))
	end
	-- A crossing between each pair of lanes that face each other.
	for column = 0, Layout.COLUMNS - 1 do
		for i = -3, 3 do
			prop(Vector3.new(12, 0.08, 2.8), CFrame.new(left + (column + 0.5) * Config.LANE_SPACING, 0.03, middle + i * 5.4), Color3.new(1, 1, 1))
		end
	end
	local pads = {}
	for index = 1, Config.LANES do
		local pad = Instance.new("SpawnLocation")
		pad.Name = `Spawn{index}`
		pad.Anchored = true
		pad.Neutral = true
		pad.Size = Vector3.new(10, 0.4, 10)
		pad.CFrame = Layout.base(index) * CFrame.new(0, 0.4, STREET + 10)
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
	local far, back = Layout.ends(level.length)
	local near = STREET
	local wide, across = RIGHT - LEFT, (LEFT + RIGHT) / 2

	-- Ground and road are laid in stretches, leaving a pit under each bridge.
	local function stretch(from: number, to: number)
		local long, middle = from - to, (from + to) / 2
		part("Ground", Vector3.new(wide, 6, long), CFrame.new(across, -3.2, middle), theme.ground, theme.groundMaterial)
		part("Road", Vector3.new(width, 1, long), CFrame.new(0, -0.5, middle), theme.road, theme.roadMaterial)
	end
	local cursor = near
	local pits: { { from: number, to: number } } = {}
	for _, o in level.obstacles do
		if o.kind == "bridge" then
			local to = o.z - (o.length or 60)
			stretch(cursor, o.z)
			cursor = to
			table.insert(pits, { from = o.z, to = to })
			local long, middle, planks, x = o.z - to, (o.z + to) / 2, o.width or 20, o.x or 0
			local metal = theme.bridge
			part("Road", Vector3.new(planks, 1, long), CFrame.new(x, -0.5, middle), metal or rgb(170, 118, 74), if metal then Enum.Material.Metal else Wood)
			for z = o.z - 4, to, -8 do
				prop(Vector3.new(planks + 1, 0.12, 1), CFrame.new(x, 0.02, z), if metal then metal:Lerp(Color3.new(0, 0, 0), 0.35) else rgb(126, 84, 52), if metal then Enum.Material.Metal else Wood)
			end
			if metal then
				for _, side in { -0.5, 0.5 } do
					prop(Vector3.new(0.7, 0.3, long), CFrame.new(x + side * planks, -0.1, middle), theme.edge, Enum.Material.Neon)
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
			for _, side in { LEFT, RIGHT } do
				prop(Vector3.new(1, 26, long), CFrame.new(side, -13.2, middle), theme.soil or theme.ground, Enum.Material.Rock)
			end
		end
	end
	stretch(cursor, far)
	part("Ground", Vector3.new(wide, 6, far - back), CFrame.new(across, -3.2, (far + back) / 2), theme.ground, theme.groundMaterial)
	if theme.sea then
		sea(theme.sea, near, back)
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
				prop(Vector3.new(0.9, 0.05, 10), CFrame.new(0, 0.02, z), Color3.new(1, 1, 1))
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
				part("Kerb", Vector3.new(1.5, 3, from - to), CFrame.new(x, 0.6, (from + to) / 2), theme.edge, if theme.lit then Enum.Material.Neon else Enum.Material.Concrete)
			end
			local wall = part("RoadEdge", Vector3.new(1.6, 60, from - to), CFrame.new(x, 30, (from + to) / 2), theme.edge)
			wall.Transparency = 1
			wall.CanQuery = false
			wall.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1)
		end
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
		elseif o.kind == "ice" then
			local long = o.length or 50
			local sheet = part("Ice", Vector3.new(width - 1.6, 0.2, long), CFrame.new(0, 0, o.z - long / 2), theme.slick or rgb(170, 226, 255), if theme.slick then Smooth else Enum.Material.Ice)
			sheet.Reflectance = 0.15
			if theme.slick then
				-- Bubbles in the slime.
				local random = Random.new(math.floor(-o.z))
				for _ = 1, long // 5 do
					local size = random:NextNumber(0.8, 2.4)
					prop(Vector3.new(0.1, size, size), CFrame.new(random:NextNumber(-0.44, 0.44) * width, 0.1, o.z - random:NextNumber(0.05, 0.95) * long) * CFrame.Angles(0, 0, math.pi / 2), theme.slick:Lerp(Color3.new(1, 1, 1), 0.45), Smooth, Enum.PartType.Cylinder)
				end
			end
			sheet.CustomPhysicalProperties = PhysicalProperties.new(1, 0.01, 0, 100, 1)
		elseif o.kind == "wave" then
			swell(o.z, height, width - 1.6, theme)
		elseif o.kind == "leftBarrier" or o.kind == "rightBarrier" then
			barrier(if o.kind == "leftBarrier" then -1 else 1, o.z, o.width or 16, width, theme)
		elseif o.kind == "roller" then
			roller(o.z, o.seconds or 5, width, theme)
		elseif o.kind ~= "bridge" then
			-- A wide cylinder sunk into the road so only `height` studs show.
			-- Tall ones are rounder, or a boat that stops at one can't climb it again.
			local radius = math.max(4, height / 0.3 - 2.2)
			local across = if o.kind == "bump" then width - 1.6 else width / 2 - 0.8
			local x = if o.kind == "leftBump" then -width / 4 elseif o.kind == "rightBump" then width / 4 else 0
			part("Bump", Vector3.new(across, radius * 2, radius * 2), CFrame.new(x, height - radius, o.z), theme.hazard, if theme.sea then Wood else Smooth, Enum.PartType.Cylinder)
		end
	end

	if theme.dressing and not theme.sea then
		-- Kept off the pits and the ice, which players have to see coming.
		Dressing.lay(theme.dressing, Random.new(index * 17), width, near, far, function(z, reach)
			for _, o in level.obstacles do
				if o.kind == "bridge" or o.kind == "ice" then
					if z - reach < o.z + 2 and z + reach > o.z - (o.length or 60) - 2 then
						return false
					end
				end
			end
			return true
		end)
	end

	-- Scenery, the same every time a level loads.
	local random = Random.new(index * 97)
	for _, side in { -1, 1 } do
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
	part("Depot", Vector3.new(DEPOT.right - DEPOT.left, 1, depth), CFrame.new(yard, -0.45, 0), rgb(206, 198, 186), Enum.Material.Concrete)
	for _, x in { DEPOT.left + 0.5, DEPOT.right - 0.5 } do
		part("Rim", Vector3.new(1, 0.9, depth), CFrame.new(x, 0.45, 0), rgb(255, 196, 50))
	end
	for _, z in { -depth / 2 + 0.5, depth / 2 - 0.5 } do
		part("Rim", Vector3.new(DEPOT.right - DEPOT.left - 2, 0.9, 1), CFrame.new(yard, 0.45, z), rgb(255, 196, 50))
	end
	local house = CFrame.new(DEPOT.right + 14, 0, 0)
prop(Vector3.new(24, 20, 56), house * CFrame.new(0, 10, 0), rgb(66, 128, 220))
	prop(Vector3.new(26, 2, 58), house * CFrame.new(0, 21, 0), rgb(44, 32, 66))
	for _, z in { -17, 0, 17 } do
		prop(Vector3.new(0.6, 13, 13), house * CFrame.new(-12.1, 6.5, z), rgb(230, 234, 244))
		prop(Vector3.new(4, 0.8, 14), house * CFrame.new(-13.6, 14, z), rgb(255, 138, 51))
	end
	sign(owner, level.name, level.color)
	local bay = part("Bay", Vector3.new(16, 0.1, 30), CFrame.new(0, 0.01, 0), rgb(255, 196, 50))
	bay.CanCollide = false
	bay.CanQuery = false
	local inner = part("Bay", Vector3.new(15, 0.12, 29), CFrame.new(0, 0.01, 0), theme.road, theme.roadMaterial)
	inner.CanCollide = false
	inner.CanQuery = false

	arch(string.upper(level.name), Config.START_Z, level.color)
	arch("DELIVERY", finish, rgb(60, 186, 100))
	for i = 0, 7 do
		for row = 0, 1 do
			prop(Vector3.new(5, 0.08, 3), CFrame.new(-17.5 + i * 5, 0.03, finish + row * 3), if (i + row) % 2 == 0 then Color3.new(1, 1, 1) else rgb(30, 30, 38))
		end
	end

	built.Parent = parent
end

return World
